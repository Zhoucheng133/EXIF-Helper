import 'dart:async';
import 'dart:convert';
import 'dart:io';

enum GeoError implements Exception {
  invalid('经纬度超出范围', 'Invalid coordinates'),
  busy('查询过于频繁，请稍后重试', 'Too many lookups. Try again later.'),
  unavailable('暂时无法连接地名服务', 'The place lookup service is unavailable'),
  noPlace('未找到该位置的地名', 'No place found for this location');

  const GeoError(this.zh, this.en);
  final String zh;
  final String en;

  @override
  String toString() => zh;
}

typedef _Json = Map<String, dynamic>;
typedef _Point = ({String lat, String lon});

class PlaceAddress {
  PlaceAddress._(this.parts);

  final Map<String, String> parts;

  factory PlaceAddress.fromProperties(Map data) {
    final values = <String, String>{};
    for (final key in [
      'country',
      'state',
      'city',
      'county',
      'district',
      'street',
    ]) {
      final raw = data[key];
      if (raw is! String) continue;
      final value = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
      if (value.isEmpty) continue;
      if (key == 'city' && values['state'] == value) values.remove('state');
      if (!values.containsValue(value)) values[key] = value;
    }
    if (values.keys.every((key) => key == 'street')) throw GeoError.noPlace;
    return PlaceAddress._(Map.unmodifiable(values));
  }

  Set<String> get defaults {
    final city = parts.containsKey('city') ? 'city' : 'state';
    final areas = ['district', 'county'].where(parts.containsKey);
    final area = areas.firstWhere(
      (key) => RegExp(r'[区區县縣旗]$').hasMatch(parts[key]!),
      orElse: () => areas.firstOrNull ?? '',
    );
    final selected = {city, area}..retainAll(parts.keys);
    if (selected.length < 2 && parts.containsKey('country')) {
      selected.add('country');
    }
    return selected;
  }

  String format(Set<String> selected) => parts.entries
      .where((entry) => selected.contains(entry.key))
      .map((entry) => entry.value)
      .join(' · ');
}

class GeoCoder {
  GeoCoder({
    String photonHost = const String.fromEnvironment(
      'PHOTON_HOST',
      defaultValue: 'photon.komoot.io',
    ),
    Future<Map<String, dynamic>> Function(Uri) fetch = _fetch,
  }) : _photonHost = photonHost,
       _request = fetch;

  final String _photonHost;
  final Future<_Json> Function(Uri) _request;
  final _cache = <_Point, PlaceAddress>{};
  final _pending = <_Point, Future<PlaceAddress>>{};

  Future<PlaceAddress> lookup(double latitude, double longitude) async {
    if (!_valid(latitude, longitude)) throw GeoError.invalid;
    // ~100 m is enough for the district label. Never send the original
    // precision, image bytes, names, or other EXIF fields.
    final point = (
      lat: latitude.toStringAsFixed(3),
      lon: longitude.toStringAsFixed(3),
    );
    final cached = _cache[point];
    if (cached != null) return cached;
    return _pending.putIfAbsent(point, () => _resolve(point));
  }

  Future<PlaceAddress> _resolve(_Point point) async {
    try {
      final result = await _photon(point);
      if (_cache.length >= 32) _cache.remove(_cache.keys.first);
      _cache[point] = result;
      return result;
    } on GeoError {
      rethrow;
    } catch (_) {
      throw GeoError.unavailable;
    } finally {
      _pending.remove(point);
    }
  }

  static bool _valid(double lat, double lon) =>
      lat.abs() <= 90 && lon.abs() <= 180;

  Future<PlaceAddress> _photon(_Point point) async {
    // Public demo for occasional requests only. Use a self-hosted PHOTON_HOST
    // for larger deployments. https://github.com/komoot/photon#demo-server
    final data = await _request(
      Uri.https(_photonHost, '/reverse', {
        'lat': point.lat,
        'lon': point.lon,
        'lang': 'default',
        'limit': '1',
        'radius': '10',
      }),
    );
    final features = data['features'];
    if (features is! List || features.isEmpty) throw GeoError.noPlace;
    final place = features.first['properties'];
    if (place is! Map) throw GeoError.noPlace;
    return PlaceAddress.fromProperties(place);
  }

  static final _lastPhoton = Stopwatch();

  static Future<_Json> _fetch(Uri uri) async {
    if (uri.host == 'photon.komoot.io') {
      if (_lastPhoton.isRunning &&
          _lastPhoton.elapsed < const Duration(seconds: 2)) {
        throw GeoError.busy;
      }
      _lastPhoton
        ..reset()
        ..start();
    }
    final client = HttpClient()
      ..userAgent = 'EXIF-Helper (+https://github.com/Zhoucheng133/EXIF-Helper)'
      ..connectionTimeout = const Duration(seconds: 4);
    try {
      return await _get(client, uri).timeout(const Duration(seconds: 7));
    } finally {
      client.close(force: true);
    }
  }

  static Future<_Json> _get(HttpClient client, Uri uri) async {
    final request = await client.getUrl(uri);
    request.followRedirects = false;
    final response = await request.close();
    if (response.statusCode == 429) throw GeoError.busy;
    if (response.statusCode != 200) throw GeoError.unavailable;
    final bytes = <int>[];
    await for (final chunk in response) {
      if (bytes.length + chunk.length > 128 * 1024) throw GeoError.unavailable;
      bytes.addAll(chunk);
    }
    return jsonDecode(utf8.decode(bytes)) as _Json;
  }
}
