import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../services/geocoding.dart';
import '../services/native_core.dart';

enum Tool { mark, edit, remove }

const fields = [
  'camMake',
  'camModel',
  'lenModel',
  'focal',
  'fNum',
  'exposureTime',
  'iso',
  'captureTime',
  'gps',
];
const gpsFields = ['latitude', 'longitude', 'altitude'];

class Photo {
  Photo(this.path, Json data, {this.sample = false})
    : width = data['width'],
      height = data['height'],
      format = data['format'],
      source = Map.unmodifiable(data['info'] as Json) {
    reset();
  }
  final String path;
  final bool sample;
  final int width, height;
  final String format;
  final Json source;
  late final Photo original = Photo(path, {
    'width': width,
    'height': height,
    'format': format,
    'info': source,
  }, sample: sample);
  final Map<String, String> draft = {};
  String get filename => p.basename(path);
  String get extension => format == 'jpeg' ? 'jpg' : 'png';

  void reset() {
    for (final key in source.keys) {
      draft[key] = _original(key);
    }
  }

  String _original(String key) {
    final value = source[key];
    if (value == null) return '';
    if (gpsFields.contains(key)) {
      return (value as num)
          .toStringAsFixed(7)
          .replaceFirst(RegExp(r'\.?0+$'), '');
    }
    return key == 'captureTime'
        ? value.toString().replaceFirst(':', '-').replaceFirst(':', '-')
        : value.toString();
  }

  String value(String key) => draft[key]?.trim() ?? '';
  bool changed(String key) => _original(key) != value(key);
  bool get dirty => draft.keys.any(changed);
  double? number(String key) => double.tryParse(value(key));
  bool get hasGps =>
      number('latitude') != null &&
      number('longitude') != null &&
      valid('latitude') &&
      valid('longitude');

  bool valid(String key) {
    final text = value(key);
    if (text.isEmpty) return true;
    if (gpsFields.contains(key)) {
      final limit = switch (key) {
        'latitude' => 90,
        'longitude' => 180,
        _ => 42949672,
      };
      final n = number(key);
      return n != null && n.abs() <= limit;
    }
    if (key == 'iso' || key == 'focal35') {
      final n = int.tryParse(text, radix: 10);
      return n != null && n > 0 && n <= 65535;
    }
    if (['exposureTime', 'fNum', 'focal'].contains(key)) {
      if (key == 'exposureTime' && text.contains('/')) {
        final parts = text.split('/');
        return parts.length == 2 &&
            parts.every((s) {
              final n = int.tryParse(s, radix: 10);
              return n != null && n > 0 && n <= 4294967295;
            });
      }
      final n = number(key);
      return n != null && n >= 0.000001 && n <= 4294967295;
    }
    if (key == 'captureTime') {
      final date = DateTime.tryParse('${text}Z');
      return date != null &&
          date.year > 0 &&
          date.toString().split('.').first == text;
    }
    return text.length <= 200;
  }

  String? get invalid {
    if (value('latitude').isEmpty != value('longitude').isEmpty) {
      return 'locationError';
    }
    for (final key in draft.keys) {
      if (changed(key) && !valid(key)) return key;
    }
    return null;
  }

  Json get patch {
    final result = <String, dynamic>{};
    for (final key in draft.keys) {
      if (changed(key)) {
        result[key] = gpsFields.contains(key) ? number(key) : value(key);
      }
    }
    if (changed('latitude') || changed('longitude')) {
      result['latitude'] = number('latitude');
      result['longitude'] = number('longitude');
      if (value('latitude').isEmpty) result['altitude'] = null;
    }
    return result;
  }

  Json get info => {...source, ...patch};
  String display(String key) {
    if (key == 'gps') {
      if (!hasGps) return '';
      return '${number("latitude")!.toStringAsFixed(4)}°, ${number("longitude")!.toStringAsFixed(4)}°';
    }
    final v = value(key);
    if (v.isEmpty) return '';
    return switch (key) {
      'focal' || 'focal35' => '$v mm',
      'fNum' => 'f/$v',
      'exposureTime' => '$v s',
      _ => v,
    };
  }

  List<String> get available =>
      fields.where((k) => display(k).isNotEmpty).toList();
}

class Layer {
  const Layer(this.png, this.ratio, this.overlay);
  final bool overlay;
  final Uint8List png;
  final double ratio;
}

class Watermark {
  bool overlay = false;
  bool dark = false;
  PlaceAddress? _address;
  PlaceAddress? get address => _address;
  Set<String> _parts = {};
  set address(PlaceAddress? value) {
    _address = value;
    _parts = value?.defaults ?? {};
  }

  String? get place => _address?.format(_parts);
  bool includesPart(String key) => _parts.contains(key);
  bool canTogglePart(String key) => !includesPart(key) || _parts.length > 1;

  void togglePart(String key) {
    if (_address?.parts.containsKey(key) != true || !canTogglePart(key)) return;
    if (!_parts.remove(key)) _parts.add(key);
  }

  final selected = fields.where((k) => k != 'gps').toSet();

  Json options(Photo photo) => {
    'info': photo.info,
    'mode': overlay ? 'overlay' : 'bar',
    'dark': dark,
    'place': place ?? '',
    'fields': photo.available.where(selected.contains).toList(),
  };

  Future<Layer?> preview(Photo photo) async {
    if (!photo.available.any(selected.contains)) return null;
    final requestedOverlay = overlay;
    final width = min(photo.width, 1600);
    final data = await NativeCore.call({
      'op': 'layer',
      'width': width,
      'height': max(1, (width * photo.height / photo.width).round()),
      'options': options(photo),
    });
    return Layer(
      data['png'],
      (data['height'] as int) / width,
      requestedOverlay,
    );
  }
}
