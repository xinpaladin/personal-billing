import 'package:riverpod/riverpod.dart';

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
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      // TODO: POST /sync/push with queued changes
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
        pendingCount: 0,
      );
    } catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }

  Future<void> pull() async {
    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      // TODO: GET /sync/pull?since={lastSyncAt}
      state = state.copyWith(
        isSyncing: false,
        lastSyncAt: DateTime.now(),
      );
    } catch (e) {
      state = state.copyWith(isSyncing: false, errorMessage: e.toString());
    }
  }
}
