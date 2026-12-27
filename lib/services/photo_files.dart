import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../studio/photo.dart';
import 'native_core.dart';

bool get desktop => Platform.isMacOS || Platform.isWindows;

class PhotoFiles {
  static Future<String?> pick({bool gallery = false}) async {
    if (gallery) {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: true,
      );
      return image?.path;
    }
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
      lockParentWindow: true,
    );
    return result?.files.single.path;
  }

  static Future<Photo> open([String? input]) async {
    await NativeCore.initialize();
    var path = input;
    if (path == null) {
      final dir = await getTemporaryDirectory();
      final folder = await Directory(
        p.join(dir.path, 'exif-helper', 'sample'),
      ).create(recursive: true);
      final file = File(p.join(folder.path, 'Alps.jpg'));
      final data = await rootBundle.load('assets/Alps.jpg');
      await file.writeAsBytes(Uint8List.sublistView(data));
      path = file.path;
    }
    final data = await NativeCore.call({'op': 'read', 'path': path});
    return Photo(path, data, sample: input == null);
  }

  static Future<String?> export(Photo photo, Tool tool, Watermark mark) async {
    final name =
        '${p.basenameWithoutExtension(photo.filename)}_${tool.name}.${photo.extension}';
    String? destination;
    if (desktop) {
      destination = await FilePicker.platform.saveFile(
        fileName: name,
        lockParentWindow: true,
        type: FileType.custom,
        allowedExtensions: photo.format == 'jpeg' ? ['jpg', 'jpeg'] : ['png'],
      );
      if (destination == null) return null;
      if (p.extension(destination).isEmpty) {
        destination += '.${photo.extension}';
      }
      final ext = p.extension(destination).toLowerCase();
      if (!(photo.format == 'jpeg' ? ['.jpg', '.jpeg'] : ['.png']).contains(
        ext,
      )) {
        throw const CoreFailure('unsupported');
      }
      if (p.equals(photo.path, destination) ||
          (await File(destination).exists() &&
              await FileSystemEntity.identical(photo.path, destination))) {
        throw const CoreFailure('same');
      }
    }
    // Sandboxed macOS grants access to just the selected file. Stage in the
    // app's own temporary directory before copying the completed result.
    final temp = destination == null || Platform.isMacOS
        ? await (await getTemporaryDirectory()).createTemp('exif-')
        : null;
    try {
      final output = temp == null ? destination! : p.join(temp.path, name);
      await NativeCore.call({
        'op': tool.name,
        'path': photo.path,
        'output': output,
        if (tool == Tool.edit) 'patch': photo.patch,
        if (tool == Tool.mark) 'options': mark.options(photo),
      });
      if (destination == null) {
        await Gal.putImage(output);
        return 'saved';
      }
      if (temp != null) await File(output).copy(destination);
      return destination;
    } finally {
      if (temp != null) await temp.delete(recursive: true);
    }
  }
}
