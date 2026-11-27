import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Wire-format prefix for encrypted sync payloads (server stores opaque string).
const syncPayloadEncPrefix = 'enc:v1:';

const _pbkdf2Iterations = 100000;
const _saltLength = 16;

final _aesGcm = AesGcm.with256bits();
final _pbkdf2 = Pbkdf2(
  macAlgorithm: Hmac.sha256(),
  iterations: _pbkdf2Iterations,
  bits: 256,
);

/// Derive a 256-bit AES key from a user sync passphrase and salt.
Future<SecretKey> deriveSyncKey({
  required String passphrase,
  required Uint8List salt,
}) {
  return _pbkdf2.deriveKeyFromPassword(
    password: passphrase,
    nonce: salt,
  );
}

/// Random salt for PBKDF2 (stored server-side per user, not secret).
Uint8List generateSyncSalt() {
  final rng = Random.secure();
  return Uint8List.fromList(
    List.generate(_saltLength, (_) => rng.nextInt(256)),
  );
}

String encodeSalt(Uint8List salt) => base64Encode(salt);

Uint8List decodeSalt(String encoded) => base64Decode(encoded);

/// Encrypt plaintext JSON for sync push. Returns `enc:v1:` + base64 envelope.
Future<String> encryptSyncPayload({
  required String plaintext,
  required SecretKey key,
}) async {
  final box = await _aesGcm.encrypt(
    utf8.encode(plaintext),
    secretKey: key,
  );
  final envelope = jsonEncode({
    'n': base64Encode(box.nonce),
    'c': base64Encode(box.cipherText),
    'm': base64Encode(box.mac.bytes),
  });
  return '$syncPayloadEncPrefix${base64Encode(utf8.encode(envelope))}';
}

/// Decrypt wire payload, or pass through legacy plaintext JSON.
Future<String> decryptSyncPayload({
  required String wirePayload,
  required SecretKey key,
}) async {
  if (!wirePayload.startsWith(syncPayloadEncPrefix)) {
    return wirePayload;
  }

  final envelopeJson = utf8.decode(
    base64Decode(wirePayload.substring(syncPayloadEncPrefix.length)),
  );
  final envelope = jsonDecode(envelopeJson) as Map<String, dynamic>;
  final box = SecretBox(
    base64Decode(envelope['c'] as String),
    nonce: base64Decode(envelope['n'] as String),
    mac: Mac(base64Decode(envelope['m'] as String)),
  );
  final clear = await _aesGcm.decrypt(box, secretKey: key);
  return utf8.decode(clear);
}

bool isEncryptedSyncPayload(String payload) =>
    payload.startsWith(syncPayloadEncPrefix);
