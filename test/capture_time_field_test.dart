import 'package:exif_helper/studio/capture_time_dialog.dart';
import 'package:exif_helper/studio/capture_time_field.dart';
import 'package:exif_helper/studio/design.dart';
import 'package:exif_helper/studio/photo.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Finder wheel(int index) => find.byKey(ValueKey('clock-$index'));
  Finder item(int index, String number) =>
      find.descendant(of: wheel(index), matching: find.text(number));
  Rect bounds(WidgetTester tester) => tester.getRect(
    find
        .descendant(
          of: find.byType(CaptureTimeDialog),
          matching: find.byType(Material),
        )
        .first,
  );

  Future<Photo> showField(WidgetTester tester) async {
    final photo = Photo('test.jpg', {
      'width': 800,
      'height': 600,
      'format': 'jpeg',
      'info': <String, dynamic>{'captureTime': '2024:02:12 17:42:08'},
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: studioTheme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 280,
              child: StatefulBuilder(
                builder: (context, update) => CaptureTimeField(
                  photo: photo,
                  onChange: () => update(() {}),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return photo;
  }

  testWidgets(
    'formats numeric entry and EXIF paste without accepting invalid dates',
    (tester) async {
      final photo = await showField(tester);
      final input = find.byType(TextFormField);
      await tester.enterText(input, '');
      expect(photo.patch['captureTime'], '');
      for (final digit in '20240229070605'.split('')) {
        await tester.enterText(input, photo.value('captureTime') + digit);
      }
      expect(photo.patch['captureTime'], '2024-02-29 07:06:05');
      expect(photo.invalid, isNull);
      await tester.enterText(input, '2025:02:29 17:42:08');
      await tester.pump();
      expect(photo.invalid, 'captureTime');
      expect(find.textContaining('Check this value'), findsOneWidget);
      await tester.enterText(input, '2024:02:12 17:42:08');
      await tester.pump();
      expect(photo.dirty, isFalse);
    },
  );

  testWidgets(
    'custom calendar and clock edit a single timestamp only on confirmation',
    (tester) async {
      final photo = await showField(tester);
      final open = find.byIcon(Icons.calendar_month_rounded);
      await tester.tap(open);
      await tester.pumpAndSettle();
      final initial = bounds(tester);
      final timePosition = tester.getCenter(wheel(1));
      await tester.tap(find.text('29'));
      await tester.pumpAndSettle();
      expect(bounds(tester), initial);
      expect(tester.getCenter(wheel(1)), timePosition);
      await tester.tap(item(0, '18'));
      await tester.pumpAndSettle();
      await tester.tap(item(1, '41'));
      await tester.pumpAndSettle();
      await tester.tap(item(2, '09'));
      await tester.pumpAndSettle();
      expect(photo.dirty, isFalse);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(photo.patch['captureTime'], '2024-02-29 18:41:09');
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.text('2024'));
      await tester.pumpAndSettle();
      expect(bounds(tester), initial);
      expect(tester.getCenter(wheel(1)), timePosition);
      await tester.tap(find.text('2025'));
      await tester.pumpAndSettle();
      expect(find.text('29'), findsNothing);
      await tester.tap(find.text('Feb'));
      await tester.pumpAndSettle();
      expect(bounds(tester), initial);
      expect(tester.getCenter(wheel(1)), timePosition);
      await tester.tap(find.text('August'));
      await tester.pumpAndSettle();
      expect(find.text('Aug'), findsOneWidget);
      expect(find.text('2025'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(photo.patch['captureTime'], '2024-02-29 18:41:09');
    },
  );

  testWidgets(
    'narrow calendar supports mouse wheel, touch and clock rollover',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.reset);
      final photo = await showField(tester);
      await tester.enterText(find.byType(TextFormField), '20241231235959');
      await tester.tap(find.byIcon(Icons.calendar_month_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.chevron_right_rounded));
      await tester.pumpAndSettle();
      expect(find.text('2025'), findsOneWidget);
      expect(find.text('Jan'), findsOneWidget);
      await tester.sendEventToBinding(
        PointerScrollEvent(
          kind: PointerDeviceKind.mouse,
          position: tester.getCenter(wheel(2)),
          scrollDelta: const Offset(0, 36),
        ),
      );
      await tester.pumpAndSettle();
      await tester.timedDrag(
        wheel(1),
        const Offset(0, -42),
        const Duration(milliseconds: 500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(photo.patch['captureTime'], '2025-01-31 23:00:00');
    },
  );

  testWidgets(
    'Chinese dark dialog keeps the EXIF time when only changing a date',
    (tester) async {
      String? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: studioTheme(Brightness.dark),
          locale: const Locale('zh', 'CN'),
          supportedLocales: const [Locale('zh', 'CN')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await showDialog<String>(
                    context: context,
                    builder: (_) => const CaptureTimeDialog(
                      initialValue: '2024-02-29 12:34:56',
                    ),
                  );
                },
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('拍摄时间'), findsOneWidget);
      expect(find.text('秒'), findsOneWidget);
      await tester.tap(find.text('2月'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('4月'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('28'));
      await tester.tap(find.text('好'));
      await tester.pumpAndSettle();
      expect(result, '2024-04-28 12:34:56');
    },
  );
}
