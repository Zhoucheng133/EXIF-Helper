import 'dart:io';
import 'package:exif_helper/services/geocoding.dart';
import 'package:exif_helper/services/native_core.dart';
import 'package:exif_helper/services/photo_files.dart';
import 'package:exif_helper/studio/photo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'draft validates shutter, dates and paired positions; patch is partial',
    () {
      final p = Photo('x.jpg', {
        'width': 10,
        'height': 20,
        'format': 'jpeg',
        'info': <String, dynamic>{
          'latitude': 0,
          'longitude': -10,
          'altitude': null,
          'captureTime': '2025:10:18 17:42:08',
          'exposureTime': '1/500',
        },
      });
      expect(p.hasGps, isTrue);
      expect(p.valid('captureTime'), isTrue);
      expect(p.patch, isEmpty);
      p.draft['latitude'] = '-45.6';
      expect(p.patch, {'latitude': -45.6, 'longitude': -10});
      p.draft['longitude'] = '';
      expect(p.invalid, 'locationError');
      p.draft['latitude'] = '';
      expect(p.patch, {'latitude': null, 'longitude': null, 'altitude': null});
      p.draft['exposureTime'] = '1/0';
      expect(p.invalid, 'exposureTime');
      p.reset();
      p.draft['captureTime'] = '2026-02-29 12:00:00';
      expect(p.invalid, 'captureTime');
    },
  );
  test(
    'native library supports editing, removing and marking a real JPEG',
    () async {
      final directory = await Directory.systemTemp.createTemp('exif-core-');
      addTearDown(() => directory.delete(recursive: true));
      final input = await PhotoFiles.open(
        File('assets/Alps.jpg').absolute.path,
      );
      expect(input.available, fields);
      expect(input.dirty, isFalse);
      final mark = Watermark();
      mark.selected.add('gps');
      mark.address = PlaceAddress.fromProperties({
        'country': '中国',
        'state': '北京市',
        'city': '北京市',
        'district': '东城区',
        'street': '东长安街',
      });
      expect(mark.options(input)['place'], '北京市 · 东城区');
      mark.togglePart('district');
      mark.togglePart('city');
      expect(mark.place, '北京市');
      mark.togglePart('street');
      mark.togglePart('country');
      expect(mark.options(input)['place'], '中国 · 北京市 · 东长安街');
      for (final style in ['bar', 'black', 'overlay']) {
        mark.overlay = style == 'overlay';
        mark.dark = style == 'black';
        final layer = await mark.preview(input);
        expect(layer!.png.length, greaterThan(1000));
        final output = '${directory.path}/$style.jpg';
        await NativeCore.call({
          'op': 'mark',
          'path': input.path,
          'output': output,
          'options': mark.options(input),
        });
        final saved = await PhotoFiles.open(output);
        expect(saved.width, input.width);
        expect(
          saved.height,
          input.height +
              (mark.overlay ? 0 : (layer.ratio * input.width).round()),
        );
        expect(saved.available, isEmpty);
      }
      final clean = '${directory.path}/clean.jpg';
      await NativeCore.call({
        'op': 'remove',
        'path': input.path,
        'output': clean,
      });
      expect((await PhotoFiles.open(clean)).available, isEmpty);
      final edited = '${directory.path}/edited.jpg';
      input.draft['camModel'] = 'Model 2';
      input.draft['iso'] = '';
      await NativeCore.call({
        'op': 'edit',
        'path': input.path,
        'output': edited,
        'patch': input.patch,
      });
      final result = await PhotoFiles.open(edited);
      expect(result.value('camModel'), 'Model 2');
      expect(result.value('iso'), '');
      expect(result.value('camMake'), input.value('camMake'));
      await expectLater(
        NativeCore.call({'op': 'remove', 'path': clean, 'output': clean}),
        throwsA(isA<CoreFailure>()),
      );
      final existing = File(edited).readAsBytesSync();
      await expectLater(
        NativeCore.call({
          'op': 'edit',
          'path': clean,
          'output': edited,
          'patch': {'iso': 'bad'},
        }),
        throwsA(isA<CoreFailure>()),
      );
      expect(File(edited).readAsBytesSync(), existing);
    },
    skip: !desktop,
  );
}
