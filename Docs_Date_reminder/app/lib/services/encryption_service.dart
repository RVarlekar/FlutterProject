import 'dart:convert';
import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionService {
  static const _keyName = 'docs_master_key_v2';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static final _algo = AesGcm.with256bits();

  String? _cachedDbPassword;

  Future<String> getDatabasePassword() async {
    if (_cachedDbPassword != null) return _cachedDbPassword!;
    final existing = await _storage.read(key: _keyName);
    if (existing != null) {
      _cachedDbPassword = existing;
      return _cachedDbPassword!;
    }
    final fresh = await _algo.newSecretKey();
    final bytes = await fresh.extractBytes();
    final hex = bytes
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    await _storage.write(key: _keyName, value: hex);
    _cachedDbPassword = hex;
    return _cachedDbPassword!;
  }

  Future<void> rotateKey() async {
    await _storage.delete(key: _keyName);
    _cachedDbPassword = null;
  }
}
