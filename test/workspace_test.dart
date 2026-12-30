import 'dart:io';
import 'dart:ui' as ui;
import 'package:exif_helper/main.dart';
import 'package:exif_helper/services/photo_files.dart';
import 'package:exif_helper/studio/preview.dart';
import 'package:exif_helper/studio/workspace.dart';
import 'package:exif_helper/studio/design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mobile canvas fills asymmetric safe areas after rotation', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (size, padding) in [
      (const Size(958, 672), const FakeViewPadding(right: 84, bottom: 34)),
      (const Size(958, 672), const FakeViewPadding(left: 84, bottom: 34)),
      (const Size(672, 958), const FakeViewPadding(top: 54, bottom: 34)),
    ]) {
      tester.view.physicalSize = size;
      tester.view.padding = padding;
      await tester.pumpWidget(
        MaterialApp(
          theme: studioTheme(
            Brightness.light,
          ).copyWith(platform: TargetPlatform.iOS),
          home: Workspace(
            desktop: false,
            language: 0,
            themeMode: 0,
            onSettings: (_, _) {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final format = find.text('JPEG  ·  PNG');
      final canvas = find
          .ancestor(of: format, matching: find.byType(ColoredBox))
          .first;
      final rect = tester.getRect(canvas);
      expect(rect.left, 0);
      expect(rect.right, size.width);
      expect(rect.bottom, size.height);
      expect(tester.getCenter(format).dx, size.width / 2);
      final settings = tester.getRect(find.byIcon(Icons.settings_outlined));
      expect(settings.right, lessThanOrEqualTo(size.width - padding.right));
      expect(settings.top, greaterThanOrEqualTo(padding.top));
      expect(find.byIcon(Icons.save_outlined), findsNothing);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('desktop and phone share the same preview, draft and tools', (
    tester,
  ) async {
    final temp = Directory.systemTemp.createTempSync('exif-app-');
    addTearDown(() => temp.deleteSync(recursive: true));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => temp.path,
    );
    SharedPreferences.setMockInitialValues({'langIndex': 1});
    final prefs = await SharedPreferences.getInstance();
    final loader = FontLoader('PuHui');
    for (final name in ['55-Regular', '85-Bold']) {
      loader.addFont(rootBundle.load('fonts/PuHuiTi-3-$name.ttf'));
    }
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 820);
    final frame = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: frame,
        child: MainApp(preferences: prefs),
      ),
    );
    Future<void> waitForLayer() async {
      for (int i = 0; i < 80; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 60));
        if (find.byType(PhotoCanvas).evaluate().isNotEmpty &&
            tester.widget<PhotoCanvas>(find.byType(PhotoCanvas)).layer !=
                null) {
          return;
        }
      }
      fail(
        'Layer failed to load. ${tester.widgetList<Text>(find.byType(Text)).map((t) => t.data)}',
      );
    }

    Future<void> capture(String name) async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 60)),
        );
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      if (!const bool.fromEnvironment('SCREENSHOTS')) return;
      await tester.runAsync(() async {
        final img =
            await (frame.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File('build/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
      });
    }

    await tester.pumpAndSettle();
    expect(find.byType(PhotoCanvas), findsNothing);
    expect(find.text('拖放照片到此处'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await capture('empty');
    expect(find.text('打开照片'), findsOneWidget);
    expect(find.byTooltip('关闭照片'), findsNothing);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('选择要处理的照片'), findsOneWidget);
    await capture('empty-phone');
    tester.view.physicalSize = const Size(1200, 820);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('打开示例照片'));
    await waitForLayer();
    final firstFrame = tester.getRect(find.byKey(const ValueKey('bar')));
    await capture('studio');
    final settled = tester.getRect(find.byKey(const ValueKey('bar')));
    expect(settled.width, greaterThan(firstFrame.width));
    expect(settled.height, greaterThan(firstFrame.height));
    expect(find.text('关闭照片'), findsOneWidget);
    expect(
      tester.getSize(find.widgetWithText(OutlinedButton, '关闭照片')),
      tester.getSize(find.widgetWithText(FilledButton, '保存照片')),
    );
    expect(find.text('LEICA SL3'), findsOneWidget);
    await tester.tap(find.text('照片叠加'));
    await tester.pump();
    expect(find.byKey(const ValueKey('bar')), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.text('底部横条'));
    await tester.pump();
    await tester.tap(find.text('照片叠加'));
    await tester.pump();
    final overlayLayer = find.byKey(const ValueKey('overlay'));
    final barLayer = find.byKey(const ValueKey('bar'));
    for (var i = 0; i < 80 && overlayLayer.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pump(const Duration(milliseconds: 140));
    expect(barLayer, findsOneWidget);
    final fade = find.descendant(
      of: overlayLayer,
      matching: find.byType(Opacity),
    );
    expect(tester.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
    await capture('overlay');
    expect(barLayer, findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester.widget<PhotoCanvas>(find.byType(PhotoCanvas)).layer?.overlay,
      isTrue,
    );
    await tester.tap(find.text('编辑 EXIF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(overlayLayer, findsNothing);
    await tester.enterText(find.byType(TextFormField).at(1), 'SL3-S');
    await tester.pump();
    await capture('edit');
    await tester.tap(find.text('水印'));
    await waitForLayer();
    await tester.pump(const Duration(milliseconds: 140));
    expect(tester.widget<Opacity>(fade).opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(tester.widget<Opacity>(fade).opacity, 1);
    expect(find.text('SL3-S'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    await tester.tap(find.text('底部横条'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await capture('phone');
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      tester.widget<PhotoCanvas>(find.byType(PhotoCanvas)).layer?.overlay,
      isFalse,
    );
    final previewStack = find
        .ancestor(of: barLayer, matching: find.byType(Stack))
        .first;
    double visibleBarHeight() =>
        tester.getBottomLeft(previewStack).dy - tester.getTopLeft(barLayer).dy;
    final fullBarHeight = visibleBarHeight();
    await tester.tap(find.text('移除 EXIF'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 140));
    expect(visibleBarHeight(), inExclusiveRange(0, fullBarHeight));
    await tester.pumpAndSettle();
    expect(barLayer, findsNothing);
    expect(find.text('保存无 EXIF 的副本'), findsOneWidget);
    await tester.tap(find.text('水印'));
    await waitForLayer();
    await tester.pump(const Duration(milliseconds: 140));
    expect(visibleBarHeight(), inExclusiveRange(0, fullBarHeight));
    await tester.pumpAndSettle();
    expect(visibleBarHeight(), closeTo(fullBarHeight, 0.01));
    await tester.tap(find.text('编辑 EXIF'));
    await tester.pumpAndSettle();
    for (final (key, value) in [
      ('latitude', '39.904'),
      ('longitude', '116.407'),
    ]) {
      final input = find.byKey(ValueKey((0, key)));
      await tester.ensureVisible(input);
      await tester.enterText(input, value);
      await tester.pump();
    }
    await tester.tap(find.text('水印'));
    await waitForLayer();
    await tester.ensureVisible(find.text('GPS 位置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('GPS 位置'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('地名'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Photon'), findsOneWidget);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    await waitForLayer();
    expect(find.text('39.9040°, 116.4070°'), findsOneWidget);
    final settingsButton = find.widgetWithIcon(
      IconButton,
      Icons.settings_outlined,
    );
    final settingsBeforeClose = tester.element(settingsButton);
    await tester.tap(find.byTooltip('关闭照片'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoCanvas), findsOneWidget);
    await tester.tap(find.byTooltip('关闭照片'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('放弃修改'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(PhotoCanvas), findsOneWidget);
    expect(tester.element(settingsButton), same(settingsBeforeClose));
    final format = find.text('JPEG  ·  PNG');
    final entering = tester.getRect(format);
    await tester.pumpAndSettle();
    expect(tester.getRect(format).width, greaterThan(entering.width));
    expect(find.byType(PhotoCanvas), findsNothing);
    expect(find.text('打开照片'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, skip: !desktop);
}
