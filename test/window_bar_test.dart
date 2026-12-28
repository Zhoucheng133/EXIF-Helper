import 'package:exif_helper/studio/design.dart';
import 'package:exif_helper/studio/photo.dart';
import 'package:exif_helper/studio/window_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:window_manager/window_manager.dart';

void main() {
  for (final platform in [TargetPlatform.windows, TargetPlatform.macOS]) {
    testWidgets('Title bar controls and drag area on $platform', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(840, 600);
      addTearDown(tester.view.reset);
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('window_manager'),
        (call) async {
          calls.add(call.method);
          if (call.method.startsWith('is')) return false;
          return null;
        },
      );
      final photo = Photo('very-long-file-name-' * 10 + 'mountain.jpg', {
        'width': 6240,
        'height': 4160,
        'format': 'jpeg',
        'info': <String, dynamic>{},
      }, sample: true);
      Future<void> show(Widget bar) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: studioTheme(Brightness.light).copyWith(platform: platform),
            home: Scaffold(body: bar),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await show(
        Column(
          children: [
            const WindowBar(),
            DocumentToolbar(
              photo: photo,
              onClosePhoto: () => calls.add('closePhoto'),
              onSettings: () => calls.add('settings'),
              onExport: () => calls.add('export'),
            ),
          ],
        ),
      );
      final buttons = find.byType(WindowCaptionButton);
      final windows = platform == TargetPlatform.windows;
      expect(buttons, findsNWidgets(windows ? 3 : 0));
      expect(find.text(photo.filename), findsOneWidget);
      final toolbar = tester.getRect(find.byType(DocumentToolbar));
      final filename = tester.getRect(find.text(photo.filename));
      final badge = tester.getRect(find.text('Sample'));
      expect(
        (filename.left + badge.right + 6) / 2,
        closeTo(toolbar.center.dx, 0.01),
      );
      expect(
        tester.getCenter(find.textContaining('6240')).dx,
        toolbar.center.dx,
      );
      expect(
        filename.left,
        greaterThan(tester.getRect(find.byType(OutlinedButton)).right),
      );
      final caption = tester.getRect(find.byType(WindowBar));
      expect(caption.height, kWindowCaptionHeight);
      expect(
        tester.getRect(find.byType(DocumentToolbar)).top,
        equals(caption.bottom),
      );
      expect(
        tester.getRect(find.text(photo.filename)).top,
        greaterThan(caption.bottom),
      );
      expect(
        tester.getCenter(find.byIcon(Icons.close_rounded)).dx,
        lessThan(tester.getCenter(find.text(photo.filename)).dx),
      );
      for (final icon in [
        Icons.close_rounded,
        Icons.settings_outlined,
        Icons.save_rounded,
      ]) {
        expect(
          tester.getRect(find.byIcon(icon)).top,
          greaterThan(caption.bottom),
        );
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();
      }
      expect(calls, containsAllInOrder(['closePhoto', 'settings', 'export']));
      expect(calls, isNot(contains('startDragging')));
      await tester.dragFrom(
        tester.getCenter(find.text(photo.filename)),
        const Offset(70, 10),
      );
      await tester.pumpAndSettle();
      expect(calls, contains('startDragging'));
      calls.clear();
      final title = caption.center;
      await tester.dragFrom(title, const Offset(70, 10));
      await tester.pumpAndSettle();
      expect(calls, contains('startDragging'));
      await tester.tapAt(title);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(title);
      await tester.pumpAndSettle();
      expect(calls, contains('maximize'));
      if (windows) {
        calls.clear();
        for (var i = 0; i < 3; i++) {
          expect(
            tester.getRect(buttons.at(i)).bottom,
            lessThanOrEqualTo(caption.bottom),
          );
          await tester.tap(buttons.at(i));
          await tester.pumpAndSettle();
        }
        expect(calls, containsAllInOrder(['minimize', 'maximize', 'close']));
      }
      await show(const WindowBar.preview());
      expect(find.byType(DocumentToolbar), findsNothing);
      expect(buttons, findsNWidgets(windows ? 3 : 0));
      expect(find.byType(DragToMoveArea), findsOneWidget);
    });
  }
}
