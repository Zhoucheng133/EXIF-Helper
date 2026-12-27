import 'package:exif_helper/services/geocoding.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Beijing uses Photon directly with rounded GPS coordinates', () async {
    final service = GeoCoder(
      fetch: (uri) async {
        expect(uri.host, 'photon.komoot.io');
        expect(uri.path, '/reverse');
        expect(uri.queryParameters['lat'], '39.904');
        expect(uri.queryParameters['lon'], '116.407');
        expect(uri.queryParameters['lang'], 'default');
        expect(uri.queryParameters.containsKey('key'), isFalse);
        return {
          'features': [
            {
              'properties': {'city': 'Beijing', 'country': 'China'},
            },
          ],
        };
      },
    );
    expect(await service.lookup(39.9042, 116.4074), 'Beijing · China');
  });

  test('WGS84 lookup is coalesced and cached', () async {
    final requests = <Uri>[];
    final service = GeoCoder(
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
  });

  test('bad coordinates send nothing', () async {
    var calls = 0;
    final service = GeoCoder(
      fetch: (_) async {
        calls++;
        return {};
      },
    );
    await expectLater(service.lookup(double.nan, 1), throwsA(GeoError.invalid));
    await expectLater(service.lookup(-90.1, 0), throwsA(GeoError.invalid));
    await expectLater(service.lookup(0, 181), throwsA(GeoError.invalid));
    expect(calls, 0);
  });

  test('network failures and rate limits are retryable', () async {
    var calls = 0;
    final service = GeoCoder(
      fetch: (uri) async {
        calls++;
        if (calls == 1) throw Exception('Network failed at $uri');
        if (calls == 2) throw GeoError.busy;
        return {
          'features': [
            {
              'properties': {'city': 'Shanghai'},
            },
          ],
        };
      },
    );
    await expectLater(service.lookup(31, 121), throwsA(GeoError.unavailable));
    await expectLater(service.lookup(31, 121), throwsA(GeoError.busy));
    expect(await service.lookup(31, 121), 'Shanghai');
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
