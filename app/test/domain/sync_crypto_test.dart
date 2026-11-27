import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/domain/sync/sync_crypto.dart';

void main() {
  test('encrypt round-trip', () async {
    final salt = generateSyncSalt();
    final key = await deriveSyncKey(passphrase: 'my-sync-pass', salt: salt);
    const plain = '{"description":"午餐","amount":42}';

    final wire = await encryptSyncPayload(plaintext: plain, key: key);
    expect(isEncryptedSyncPayload(wire), isTrue);

    final back = await decryptSyncPayload(wirePayload: wire, key: key);
    expect(back, plain);
  });

  test('legacy plaintext passes through decrypt', () async {
    final salt = generateSyncSalt();
    final key = await deriveSyncKey(passphrase: 'x', salt: salt);
    const legacy = '{"description":"old"}';

    final back = await decryptSyncPayload(wirePayload: legacy, key: key);
    expect(back, legacy);
  });

  test('wrong passphrase fails decrypt', () async {
    final salt = generateSyncSalt();
    final key = await deriveSyncKey(passphrase: 'correct', salt: salt);
    final wrong = await deriveSyncKey(passphrase: 'wrong', salt: salt);

    final wire = await encryptSyncPayload(
      plaintext: jsonEncode({'a': 1}),
      key: key,
    );

    expect(
      () => decryptSyncPayload(wirePayload: wire, key: wrong),
      throwsA(isA<Exception>()),
    );
  });

  test('salt encode/decode round-trip', () {
    final salt = generateSyncSalt();
    expect(decodeSalt(encodeSalt(salt)), salt);
  });
}
