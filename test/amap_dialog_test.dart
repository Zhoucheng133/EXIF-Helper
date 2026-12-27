import 'package:exif_helper/services/amap_key_store.dart';
import 'package:exif_helper/studio/amap_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('keys are masked, replaceable, cancelable and removable', (
    tester,
  ) async {
    FlutterSecureStorage.setMockInitialValues({});
    final store = AmapKeyStore();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => AmapDialog(store: store),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String name) async {
      await tester.pump();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
    }

    await tap('Open');
    expect(
      tester.widget<TextField>(find.byType(TextField)).obscureText,
      isTrue,
    );
    await tester.enterText(find.byType(TextField), '  key-one ');
    await tap('Save');
    expect(await store.read(), 'key-one');
    await tap('Open');
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller?.text,
      isEmpty,
    );
    await tester.enterText(find.byType(TextField), 'not-saved');
    await tap('Cancel');
    expect(await store.read(), 'key-one');
    await tap('Open');
    await tester.enterText(find.byType(TextField), 'key-two');
    await tap('Save');
    expect(await store.read(), 'key-two');
    await tap('Open');
    await tap('Clear');
    expect(await store.read(), isEmpty);
  });
}
