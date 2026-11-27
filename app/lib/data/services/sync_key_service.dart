import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../domain/sync/sync_crypto.dart';

/// Holds the derived sync key in memory after unlock; persists salt locally.
class SyncKeyService {
  final FlutterSecureStorage _storage;
  static const _localSaltKey = 'sync_key_salt';

  SecretKey? _sessionKey;
  Uint8List? _salt;

  SyncKeyService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  bool get isUnlocked => _sessionKey != null;

  Uint8List? get salt => _salt;

  Future<void> lock() async {
    _sessionKey = null;
  }

  Future<void> unlock({
    required String passphrase,
    required Uint8List salt,
  }) async {
    _salt = salt;
    _sessionKey = await deriveSyncKey(passphrase: passphrase, salt: salt);
    await _storage.write(key: _localSaltKey, value: encodeSalt(salt));
  }

  /// First device: generate salt, derive key, caller uploads salt to server.
  Future<Uint8List> setupNewSalt({required String passphrase}) async {
    final salt = generateSyncSalt();
    await unlock(passphrase: passphrase, salt: salt);
    return salt;
  }

  Future<Uint8List?> readCachedSalt() async {
    final raw = await _storage.read(key: _localSaltKey);
    if (raw == null) return null;
    return decodeSalt(raw);
  }

  Future<void> clear() async {
    _sessionKey = null;
    _salt = null;
    await _storage.delete(key: _localSaltKey);
  }

  Future<String> encryptPayload(String plaintext) async {
    final key = _sessionKey;
    if (key == null) {
      throw StateError('Sync key locked');
    }
    return encryptSyncPayload(plaintext: plaintext, key: key);
  }

  Future<String> decryptPayload(String wire) async {
    if (!isEncryptedSyncPayload(wire)) {
      return wire;
    }
    final key = _sessionKey;
    if (key == null) {
      throw StateError('Sync key locked');
    }
    return decryptSyncPayload(wirePayload: wire, key: key);
  }
}
