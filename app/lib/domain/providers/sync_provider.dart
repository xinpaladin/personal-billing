import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/database.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/database_provider.dart';
import '../../data/services/sync_service.dart';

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

final syncStateProvider =
    NotifierProvider<SyncNotifier, SyncState>(SyncNotifier.new);

class SyncNotifier extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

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

      final changes = queue.map((item) => SyncChange(
            tableName: item.tableName,
            recordId: item.recordId,
            action: item.action,
            payload: item.payload,
            clientTs: item.createdAt.toIso8601String(),
          )).toList();

      await syncService.push(
        deviceId: authState.deviceId!,
        changes: changes,
      );

      final ids = queue.map((item) => item.id).toList();
      await db.deleteSyncQueueItems(ids);

      final remaining = await db.allSyncQueueItems();

      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        pendingCount: remaining.length,
      );
    } on Exception catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }

  Future<void> pull() async {
    final authState = ref.read(authStateProvider);
    if (authState.deviceId == null) return;

    final db = ref.read(databaseProvider);
    final syncService = ref.read(syncServiceProvider);

    state = state.copyWith(isSyncing: true, clearError: true);

    try {
      final since = state.lastSyncAt?.toUtc().toIso8601String() ??
          DateTime.utc(2020, 1, 1).toIso8601String();

      final changes = await syncService.pull(since: since);

      for (final change in changes) {
        if (change.action == 'delete') {
          await db.deleteBySyncChange(change.tableName, change.recordId);
        } else {
          await db.upsertSyncChange(
              change.tableName, change.recordId, change.payload);
        }
      }

      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
      );
    } on Exception catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }
}
