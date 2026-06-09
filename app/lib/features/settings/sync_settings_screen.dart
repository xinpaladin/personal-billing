import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers/auth_provider.dart';
import '../../domain/providers/sync_provider.dart';

class SyncSettingsScreen extends ConsumerWidget {
  const SyncSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final syncState = ref.watch(syncStateProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('同步设置'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        authState.status == AuthStatus.loggedIn
                            ? Icons.cloud_done
                            : Icons.cloud_off,
                        color: authState.status == AuthStatus.loggedIn
                            ? Colors.green
                            : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        authState.status == AuthStatus.loggedIn
                            ? '已连接云端'
                            : '未登录',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  if (authState.status == AuthStatus.loggedIn) ...[
                    const Divider(height: 24),
                    _SyncInfoRow(
                        label: '待同步', value: '${syncState.pendingCount} 条'),
                    if (syncState.lastSyncAt != null)
                      _SyncInfoRow(
                        label: '上次同步',
                        value: _formatTime(syncState.lastSyncAt!),
                      ),
                    if (syncState.errorMessage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          syncState.errorMessage!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        FilledButton.icon(
                          onPressed:
                              syncState.isSyncing ? null : () => _syncNow(ref),
                          icon: syncState.isSyncing
                              ? const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2),
                                )
                              : const Icon(Icons.sync),
                          label: Text(syncState.isSyncing ? '同步中...' : '立即同步'),
                        ),
                      ],
                    ),
                  ] else
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '登录后可在多设备间同步账单、资产和标签数据',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey,
                            ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (authState.status == AuthStatus.loggedIn)
            Card(
              child: ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('退出登录'),
                subtitle: const Text('本地数据不会丢失'),
                onTap: () => _logout(ref),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _syncNow(WidgetRef ref) async {
    final syncNotifier = ref.read(syncStateProvider.notifier);
    await syncNotifier.push();
    await syncNotifier.pull();
  }

  void _logout(WidgetRef ref) {
    showDialog(
      context: (ref.context as BuildContext),
      builder: (ctx) => AlertDialog(
        title: const Text('确认退出'),
        content: const Text('退出登录后，本地数据不会丢失。下次登录可继续同步。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(authStateProvider.notifier).logout();
            },
            child: const Text('退出'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    return '${dt.year}-${_pad(dt.month)}-${_pad(dt.day)} '
        '${_pad(dt.hour)}:${_pad(dt.minute)}';
  }

  String _pad(int n) => n.toString().padLeft(2, '0');
}

class _SyncInfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _SyncInfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: Colors.grey)),
          const Spacer(),
          Text(value),
        ],
      ),
    );
  }
}
