import 'package:riverpod/riverpod.dart';

import '../services/backup_service.dart';
import 'database_provider.dart';

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(ref.watch(databaseProvider));
});

final exportBackupProvider = Provider((ref) {
  final service = ref.read(backupServiceProvider);
  return () => service.exportToJsonString();
});

final restoreBackupProvider = Provider((ref) {
  final service = ref.read(backupServiceProvider);
  return (String json) => service.restoreFromJsonString(json);
});

final previewBackupProvider = Provider((ref) {
  final service = ref.read(backupServiceProvider);
  return (String json) => service.previewFromJsonString(json);
});
