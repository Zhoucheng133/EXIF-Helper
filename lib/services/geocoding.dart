import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'amap_area.dart';

enum GeoError implements Exception {
  invalid('经纬度超出范围', 'Invalid coordinates'),
  missingKey('请先填写高德地图 Web 服务 Key', 'Enter an AMap Web Service key first'),
  denied('高德服务请求失败，请检查密钥与配额', 'Check your AMap Web Service key and quota'),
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
typedef _Point = ({bool amap, String lat, String lon});

/// Invoke only for a user-requested place name. No background lookups or
/// automatic failover to a second provider with a user's coordinates.
class GeoCoder {
  GeoCoder({
    String amapKey = '',
    String photonHost = const String.fromEnvironment(
      'PHOTON_HOST',
      defaultValue: 'photon.komoot.io',
    ),
    Future<Map<String, dynamic>> Function(Uri) fetch = _fetch,
  }) : _amapKey = amapKey.trim(),
       _photonHost = photonHost,
       _request = fetch;

  final String _amapKey;
  final String _photonHost;
  final Future<_Json> Function(Uri) _request;
  final _cache = <_Point, String>{};
  final _pending = <_Point, Future<String>>{};

  /// Local routing by photo coordinates, independent of UI language and IP.
  /// Allow 0.04° around edges for generalized coastlines and border towns.
  static bool usesAmap(double latitude, double longitude) {
    if (latitude < 18 || latitude > 54 || longitude < 73 || longitude > 135) {
      return false;
    }
    final x = longitude * 100;
    final y = latitude * 100;
    for (final ring in amapArea) {
      var inside = false;
      var (ax, ay) = ring.last;
      for (final (bx, by) in ring) {
        final dx = bx - ax;
        final dy = by - ay;
        if ((ay > y) != (by > y) && x < ax + dx * (y - ay) / dy) {
          inside = !inside;
        }
        final length2 = dx * dx + dy * dy;
        if (length2 > 0) {
          final t = (((x - ax) * dx + (y - ay) * dy) / length2).clamp(0, 1);
          final u = x - ax - dx * t;
          final v = y - ay - dy * t;
          if (u * u + v * v <= 16) return true;
        }
        ax = bx;
        ay = by;
      }
      if (inside) return true;
    }
    return false;
  }

  Future<String> lookup(double latitude, double longitude) async {
    if (!_valid(latitude, longitude)) throw GeoError.invalid;
    // ~100 m is enough for the district label. Never send the original
    // precision, image bytes, names, or other EXIF fields.
    final point = (
      amap: usesAmap(latitude, longitude),
      lat: latitude.toStringAsFixed(3),
      lon: longitude.toStringAsFixed(3),
    );
    final cached = _cache[point];
    if (cached != null) return cached;
    return _pending.putIfAbsent(point, () => _resolve(point));
  }

  Future<String> _resolve(_Point point) async {
    try {
      final result = point.amap ? await _amap(point) : await _photon(point);
      if (result.isEmpty) throw GeoError.noPlace;
      if (_cache.length >= 32) _cache.remove(_cache.keys.first);
      _cache[point] = result;
      return result;
    } on GeoError {
      rethrow;
    } catch (_) {
      // Network exceptions may contain the full URL, including the Web key.
      throw GeoError.unavailable;
    } finally {
      _pending.remove(point);
    }
  }

  static bool _valid(double lat, double lon) =>
      lat.abs() <= 90 && lon.abs() <= 180;

  Future<_Json> _amapRequest(String path, Map<String, String> params) async {
    if (_amapKey.isEmpty) throw GeoError.missingKey;
    final data = await _request(
      Uri.https('restapi.amap.com', '/v3/$path', {
        'key': _amapKey,
        'output': 'JSON',
        ...params,
      }),
    );
    if (data['status'].toString() != '1') throw GeoError.denied;
    return data;
  }

  Future<String> _amap(_Point point) async {
    // AMap expects longitude first and at most six decimal places.
    // https://developer.amap.com/api/webservice/guide/api/convert
    final converted = await _amapRequest('assistant/coordinate/convert', {
      'coordsys': 'gps',
      'locations': '${point.lon},${point.lat}',
    });
    final parts = (converted['locations'] as String).split(',');
    if (parts.length != 2) throw GeoError.unavailable;
    final lon = double.parse(parts.first);
    final lat = double.parse(parts.last);
    if (!_valid(lat, lon)) throw GeoError.unavailable;

    // https://developer.amap.com/api/webservice/guide/api/georegeo
    final data = await _amapRequest('geocode/regeo', {
      'location': '${lon.toStringAsFixed(6)},${lat.toStringAsFixed(6)}',
      'extensions': 'base',
    });
    final regeocode = data['regeocode'];
    if (regeocode is! Map) throw GeoError.noPlace;
    final address = regeocode['addressComponent'];
    if (address is! Map) throw GeoError.noPlace;
    // Municipalities may return [] for city. Skip street/house details.
    return _label([
      _first(address, ['city', 'province']),
      _first(address, ['district', 'township']),
    ]);
  }

  Future<String> _photon(_Point point) async {
    // Public demo for occasional requests only. Use a self-hosted PHOTON_HOST
    // for larger deployments. https://github.com/komoot/photon#demo-server
    final data = await _request(
      Uri.https(_photonHost, '/reverse', {
        'lat': point.lat,
        'lon': point.lon,
        'lang': 'en',
        'limit': '1',
        'radius': '10',
      }),
    );
    final features = data['features'];
    if (features is! List || features.isEmpty) throw GeoError.noPlace;
    final place = features.first['properties'];
    if (place is! Map) throw GeoError.noPlace;
    return _label([
      _first(place, ['city', 'county', 'district', 'state']),
      _first(place, ['country']),
    ]);
  }

  static String _first(Map data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim().replaceAll(RegExp(r'\s+'), ' ');
      }
    }
    return '';
  }

  static String _label(List<String> parts) =>
      parts.where((s) => s.isNotEmpty).toSet().join(' · ');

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
