import 'package:exif_helper/studio/about_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('About shows version, opens links and closes', (tester) async {
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => ExifAboutDialog(
                version: '2.0.0',
                onGitHub: () => opened = true,
              ),
            ),
            child: const Text('About'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('EXIF Helper'), findsOneWidget);
    expect(find.text('v2.0.0'), findsOneWidget);
    await tester.tap(find.text('GitHub'));
    expect(opened, isTrue);
    await tester.tap(find.byIcon(Icons.description_outlined));
    await tester.pumpAndSettle();
    expect(find.byType(LicensePage), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(find.byType(ExifAboutDialog), findsNothing);
  });
}
