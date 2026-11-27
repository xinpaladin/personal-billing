import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/providers/auth_provider.dart';
import '../../data/providers/database_provider.dart';
import '../../data/services/sync_applier.dart';
import '../../data/providers/sync_key_provider.dart';
import '../../data/services/sync_service.dart';

const _lastSyncKey = 'last_sync_at';

class SyncState {
  final bool isSyncing;
  final DateTime? lastSyncAt;
  final int pendingCount;
  final String? errorMessage;

  const SyncState({
    this.isSyncing = false,
    this.lastSyncAt,
    this.pendingCount = 0,
    this.errorMessage,
  });

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncAt,
    bool clearLastSyncAt = false,
    int? pendingCount,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncAt: clearLastSyncAt ? null : (lastSyncAt ?? this.lastSyncAt),
      pendingCount: pendingCount ?? this.pendingCount,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final syncApplierProvider = Provider<SyncApplier>((ref) {
  return SyncApplier(ref.watch(databaseProvider));
});

final syncStateProvider =
    NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() {
    Future.microtask(refreshPendingCount);
    return const SyncState();
  }

  Future<DateTime?> _readStoredLastSync() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastSyncKey);
    if (raw == null) return null;
    return DateTime.parse(raw);
  }

  Future<void> _writeLastSync(DateTime dt) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastSyncKey, dt.toUtc().toIso8601String());
    state = state.copyWith(lastSyncAt: dt);
  }

  Future<DateTime> _sinceTimestamp() async {
    final stored = state.lastSyncAt ?? await _readStoredLastSync();
    return stored ?? DateTime.utc(2020, 1, 1);
  }

  Future<void> refreshPendingCount() async {
    final db = ref.read(databaseProvider);
    final queue = await db.allSyncQueueItems();
    final stored = await _readStoredLastSync();
    state = state.copyWith(
      pendingCount: queue.length,
      lastSyncAt: state.lastSyncAt ?? stored,
    );
  }

  Future<void> syncNow() async {
    await push();
    await pull();
  }

  Future<void> push() async {
    final authState = ref.read(authStateProvider);
    if (authState.deviceId == null) return;

    final db = ref.read(databaseProvider);
    final syncService = ref.read(syncServiceProvider);

    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      final queue = await db.allSyncQueueItems();
      if (queue.isEmpty) {
        state = state.copyWith(isSyncing: false, pendingCount: 0);
        return;
      }

      final syncKey = ref.read(syncKeyServiceProvider);
      if (!syncKey.isUnlocked) {
        throw StateError('请先输入同步密码');
      }

      final changes = <SyncChange>[];
      for (final item in queue) {
        changes.add(SyncChange(
          tableName: item.syncTable,
          recordId: item.recordId,
          action: item.action,
          payload: await syncKey.encryptPayload(item.payload),
          clientTs: item.createdAt.toIso8601String(),
        ));
      }

      final serverTs = await syncService.push(
        deviceId: authState.deviceId!,
        changes: changes,
      );

      final ids = queue.map((item) => item.id).toList();
      await db.deleteSyncQueueItems(ids);

      final remaining = await db.allSyncQueueItems();
      await _writeLastSync(DateTime.parse(serverTs).toUtc());

      state = state.copyWith(
        isSyncing: false,
        pendingCount: remaining.length,
      );
    } on Exception catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }

  Future<void> pull() async {
    final authState = ref.read(authStateProvider);
    if (authState.deviceId == null) return;

    final syncService = ref.read(syncServiceProvider);
    final applier = ref.read(syncApplierProvider);

    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      final since = (await _sinceTimestamp()).toUtc().toIso8601String();
      final changes = await syncService.pull(since: since);

      DateTime? latest;
      final syncKey = ref.read(syncKeyServiceProvider);
      if (!syncKey.isUnlocked) {
        throw StateError('请先输入同步密码');
      }

      for (final change in changes) {
        final plaintext = await syncKey.decryptPayload(change.payload);
        await applier.apply(
          tableName: change.tableName,
          recordId: change.recordId,
          action: change.action,
          payload: plaintext,
        );
        latest = _maxTime(latest, change.serverTs);
      }

      if (latest != null) {
        await _writeLastSync(latest.toUtc());
      } else if (changes.isEmpty) {
        state = state.copyWith(isSyncing: false);
        return;
      }

      state = state.copyWith(isSyncing: false);
    } on Exception catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }

  DateTime? _maxTime(DateTime? a, DateTime b) {
    if (a == null) return b;
    return a.isAfter(b) ? a : b;
  }
}
