import 'dart:io';

import 'package:exif_helper/studio/about_dialog.dart';
import 'package:exif_helper/studio/settings.dart';
import 'package:exif_helper/studio/workspace.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  testWidgets('macOS menu opens the Flutter dialogs once', (tester) async {
    PackageInfo.setMockInitialValues(
      appName: 'EXIF Helper',
      packageName: 'exif_helper',
      version: '2.0.1',
      buildNumber: '1',
      buildSignature: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Workspace(
          desktop: true,
          language: 0,
          themeMode: 0,
          onSettings: (_, _) {},
        ),
      ),
    );
    Future<void> menu(String action) async {
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'exif_helper/menu',
        const StandardMethodCodec().encodeMethodCall(MethodCall(action)),
        (_) {},
      );
      await tester.pumpAndSettle();
    }

    await menu('settings');
    await menu('settings');
    expect(find.byType(Preferences), findsOneWidget);
    await menu('about');
    await menu('about');
    expect(find.byType(ExifAboutDialog), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(Preferences), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.byType(Preferences), findsNothing);
    await menu('about');
    expect(find.text('v2.0.1'), findsOneWidget);
  }, skip: !Platform.isMacOS);
}
