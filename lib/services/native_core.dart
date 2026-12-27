import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

typedef Json = Map<String, dynamic>;

class CoreFailure implements Exception {
  const CoreFailure(this.reason);
  final String reason;
  @override
  String toString() => reason;
}

DynamicLibrary _library() {
  // The test runner uses the installed project library, applications use
  // their own bundle. Never search the working directory for an app DLL.
  if (Platform.isIOS) return DynamicLibrary.process();
  if (Platform.isAndroid) return DynamicLibrary.open('image.so');
  final file = Platform.isWindows ? 'image.dll' : 'image.dylib';
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return DynamicLibrary.open(p.absolute(Platform.operatingSystem, file));
  }
  final executable = p.dirname(Platform.resolvedExecutable);
  return DynamicLibrary.open(
    Platform.isMacOS
        ? p.normalize(p.join(executable, '..', 'Frameworks', file))
        : p.join(executable, file),
  );
}

void _installFonts((TransferableTypedData, TransferableTypedData) files) {
  final regular = files.$1.materialize().asUint8List();
  final bold = files.$2.materialize().asUint8List();
  final register = _library()
      .lookupFunction<
        Int32 Function(Pointer<Uint8>, Int32, Pointer<Uint8>, Int32),
        int Function(Pointer<Uint8>, int, Pointer<Uint8>, int)
      >('SetPhotoFonts');
  using((arena) {
    Pointer<Uint8> copy(Uint8List bytes) {
      final data = arena<Uint8>(bytes.length);
      data.asTypedList(bytes.length).setAll(0, bytes);
      return data;
    }

    if (register(copy(regular), regular.length, copy(bold), bold.length) != 1) {
      throw const CoreFailure('missingCore');
    }
  });
}

Json _call(Json request) {
  final lib = _library();
  final process = lib
      .lookupFunction<
        Pointer<Utf8> Function(Pointer<Utf8>),
        Pointer<Utf8> Function(Pointer<Utf8>)
      >('ProcessPhoto');
  final release = lib
      .lookupFunction<
        Void Function(Pointer<Void>),
        void Function(Pointer<Void>)
      >('FreeMemory');
  return using((arena) {
    final result = process(jsonEncode(request).toNativeUtf8(allocator: arena));
    if (result == nullptr) throw const CoreFailure('failed');
    try {
      final data = jsonDecode(result.toDartString()) as Json;
      if (data['error'] case final String error) throw CoreFailure(error);
      if (data['png'] case final String bytes) {
        data['png'] = base64Decode(bytes);
      }
      return data;
    } finally {
      release(result.cast());
    }
  });
}

class NativeCore {
  static Future<void>? _initializing;

  static Future<void> initialize() async {
    try {
      await (_initializing ??= _loadFonts());
    } catch (e, stack) {
      if (kDebugMode) debugPrint("Native initialization failed: $e\n$stack");
      _initializing = null;
      throw const CoreFailure('missingCore');
    }
  }

  static Future<void> _loadFonts() async {
    Future<TransferableTypedData> font(String weight) async =>
        TransferableTypedData.fromList([
          await rootBundle.load('fonts/PuHuiTi-3-$weight.ttf'),
        ]);
    await compute(_installFonts, (
      await font('55-Regular'),
      await font('85-Bold'),
    ));
  }

  static Future<Json> call(Json request) => compute(_call, request);
}
