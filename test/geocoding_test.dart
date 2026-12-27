import 'package:exif_helper/services/geocoding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('routing uses a local outline, not an Asia-wide bounding rectangle', () {
    for (final (lat, lon) in [
      (39.9042, 116.4074), // Beijing
      (31.2304, 121.4737), // Shanghai
      (22.5431, 114.0579), // Shenzhen
      (18.2528, 109.5119), // Sanya
      (22.3193, 114.1694), // Hong Kong
      (22.1987, 113.5439), // Macau
      (29.652, 91.1721), // Lhasa
      (43.8256, 87.6168), // Ürümqi
      (45.8038, 126.535), // Harbin
      (24.4798, 118.0894), // Xiamen
    ]) {
      expect(GeoCoder.usesAmap(lat, lon), isTrue, reason: '($lat, $lon)');
    }
    for (final (lat, lon) in [
      (37.5665, 126.978), // Seoul
      (33.5902, 130.4017), // Fukuoka
      (47.8864, 106.9057), // Ulaanbaatar
      (21.0285, 105.8542), // Hanoi
      (27.7172, 85.324), // Kathmandu
      (28.6139, 77.209), // New Delhi
      (43.1155, 131.8855), // Vladivostok
      (1.3521, 103.8198), // Singapore
      (-33.8688, 151.2093), // Sydney
    ]) {
      expect(GeoCoder.usesAmap(lat, lon), isFalse, reason: '($lat, $lon)');
    }
  });

  test('AMap converts GPS first and omits detailed street addresses', () async {
    final requests = <Uri>[];
    final service = GeoCoder(
      amapKey: 'test-key',
      fetch: (uri) async {
        requests.add(uri);
        if (uri.path.endsWith('/convert')) {
          return {'status': '1', 'locations': '116.41402919,39.90500199'};
        }
        return {
          'status': '1',
          'regeocode': {
            'formatted_address': '北京市东城区某街道1号',
            'addressComponent': {
              'province': '北京市',
              'city': [],
              'district': '东城区',
            },
          },
        };
      },
    );
    final place = await service.lookup(39.9042, 116.4074);
    expect(place, '北京市 · 东城区');
    expect(requests, hasLength(2));
    for (final uri in requests) {
      expect(uri.scheme, 'https');
      expect(uri.host, 'restapi.amap.com');
      expect(uri.queryParameters['key'], 'test-key');
    }
    expect(requests.first.path, '/v3/assistant/coordinate/convert');
    expect(requests.first.queryParameters['coordsys'], 'gps');
    expect(requests.first.queryParameters['locations'], '116.407,39.904');
    expect(requests.last.path, '/v3/geocode/regeo');
    expect(requests.last.queryParameters['location'], '116.414029,39.905002');
  });

  test('AMap city and district labels are normalized and distinct', () async {
    final service = GeoCoder(
      amapKey: 'test-key',
      fetch: (uri) async {
        if (uri.path.endsWith('/convert')) {
          return {'status': 1, 'locations': '114.063,22.541'};
        }
        return {
          'status': 1,
          'regeocode': {
            'addressComponent': {
              'province': '广东省',
              'city': '深圳市',
              'district': '  福田区 ',
              'township': '某街道',
            },
          },
        };
      },
    );
    expect(await service.lookup(22.5431, 114.0579), '深圳市 · 福田区');
  });

  test('outside AMap the WGS84 lookup is coalesced and cached', () async {
    final requests = <Uri>[];
    final service = GeoCoder(
      amapKey: 'private-key',
      photonHost: 'photon.example.org',
      fetch: (uri) async {
        requests.add(uri);
        return {
          'features': [
            {
              'properties': {
                'city': ' Paris  ',
                'street': 'Rue de Rivoli',
                'country': 'France',
              },
            },
          ],
        };
      },
    );
    final lookups = await Future.wait([
      service.lookup(48.85661, 2.35221),
      service.lookup(48.85662, 2.35222),
    ]);
    expect(lookups, everyElement('Paris · France'));
    expect(await service.lookup(48.8566, 2.3522), 'Paris · France');
    final uri = requests.single;
    expect(uri.scheme, 'https');
    expect(uri.host, 'photon.example.org');
    expect(uri.path, '/reverse');
    expect(uri.queryParameters['lon'], '2.352');
    expect(uri.queryParameters['lat'], '48.857');
    expect(uri.toString(), isNot(contains('private-key')));
  });

  test('missing credentials and bad coordinates send nothing', () async {
    var calls = 0;
    final service = GeoCoder(
      amapKey: '',
      fetch: (_) async {
        calls++;
        return {};
      },
    );
    await expectLater(service.lookup(31, 121), throwsA(GeoError.missingKey));
    await expectLater(service.lookup(double.nan, 1), throwsA(GeoError.invalid));
    await expectLater(service.lookup(-90.1, 0), throwsA(GeoError.invalid));
    await expectLater(service.lookup(0, 181), throwsA(GeoError.invalid));
    expect(calls, 0);
  });

  test('network and API failures hide credentials and are retryable', () async {
    var calls = 0;
    final service = GeoCoder(
      amapKey: 'private-key',
      fetch: (uri) async {
        calls++;
        if (calls == 1) throw Exception('Network failed at $uri');
        if (calls == 2) return {'status': '0', 'info': 'INVALID_USER_KEY'};
        return {'status': '1', 'locations': '0,999'};
      },
    );
    await expectLater(service.lookup(31, 121), throwsA(GeoError.unavailable));
    await expectLater(service.lookup(31, 121), throwsA(GeoError.denied));
    await expectLater(service.lookup(31, 121), throwsA(GeoError.unavailable));
    expect(calls, 3);
  });

  test(
    'empty results do not silently expose the original coordinates',
    () async {
      final service = GeoCoder(fetch: (_) async => {'features': []});
      await expectLater(service.lookup(0, 0), throwsA(GeoError.noPlace));
    },
  );
}
