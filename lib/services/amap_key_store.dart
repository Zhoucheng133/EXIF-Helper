import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Access the user's key only when configuring AMap or looking up a place
/// that uses it. A failed Keychain write must never fall back to plaintext.
class AmapKeyStore {
  static const _entry = 'exif_helper.amap.web.key';
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );

  Future<String> read() async =>
      (await _storage.read(key: _entry))?.trim() ?? '';

  Future<void> save(String key) async {
    final value = key.trim();
    if (value.isEmpty) {
      await _storage.delete(key: _entry);
    } else {
      await _storage.write(key: _entry, value: value);
    }
    if (await read() != value) throw StateError('keyStorage');
  }
}
