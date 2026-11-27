import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/sync/sync_crypto.dart';
import '../services/auth_service.dart';
import '../services/sync_key_service.dart';
import 'auth_provider.dart';

final syncKeyServiceProvider = Provider<SyncKeyService>((ref) {
  return SyncKeyService();
});

Future<void> unlockSyncKeyWithDeps({
  required SyncKeyService service,
  required AuthService auth,
  required String syncPassphrase,
  String? serverSaltB64,
}) async {
  if (serverSaltB64 == null || serverSaltB64.isEmpty) {
    final salt = await service.setupNewSalt(passphrase: syncPassphrase);
    await auth.putSyncKeySalt(encodeSalt(salt));
  } else {
    await service.unlock(
      passphrase: syncPassphrase,
      salt: decodeSalt(serverSaltB64),
    );
  }
}

Future<void> unlockSyncKey(
  Ref ref, {
  required String syncPassphrase,
  String? serverSaltB64,
}) {
  return unlockSyncKeyWithDeps(
    service: ref.read(syncKeyServiceProvider),
    auth: ref.read(authServiceProvider),
    syncPassphrase: syncPassphrase,
    serverSaltB64: serverSaltB64,
  );
}
