import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/providers/auth_provider.dart';
import '../../core/server_config.dart';
import '../../data/providers/server_config_provider.dart';
import '../../data/providers/sync_key_provider.dart';
import '../../data/services/auth_service.dart';
import '../../domain/providers/sync_provider.dart';

class SyncSettingsScreen extends ConsumerStatefulWidget {
  const SyncSettingsScreen({super.key});

  @override
  ConsumerState<SyncSettingsScreen> createState() => _SyncSettingsScreenState();
}

class _SyncSettingsScreenState extends ConsumerState<SyncSettingsScreen> {
  final _apiUrlCtrl = TextEditingController();
  @override
  void dispose() {
    _apiUrlCtrl.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(authStateProvider.notifier).checkLoginStatus();
      final url = await ServerConfig.loadBaseUrl();
      if (mounted) _apiUrlCtrl.text = url;
      await ref.read(syncStateProvider.notifier).refreshPendingCount();
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final syncState = ref.watch(syncStateProvider);
    final syncKey = ref.watch(syncKeyServiceProvider);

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
                  Text('API 地址', style: Theme.of(context).textTheme.titleSmall),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _apiUrlCtrl,
                    decoration: const InputDecoration(
                      hintText: 'http://127.0.0.1:8000',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () async {
                        await ref
                            .read(serverBaseUrlProvider.notifier)
                            .setBaseUrl(_apiUrlCtrl.text);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('API 地址已保存')),
                          );
                        }
                      },
                      child: const Text('保存地址'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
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
                      label: 'E2E 加密',
                      value: syncKey.isUnlocked ? '已解锁' : '未解锁',
                    ),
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
                    if (!syncKey.isUnlocked) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: () => _unlockSync(context, ref),
                        icon: const Icon(Icons.lock_open),
                        label: const Text('输入同步密码'),
                      ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: syncState.isSyncing || !syncKey.isUnlocked
                          ? null
                          : () => _syncNow(ref),
                      icon: syncState.isSyncing
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.sync),
                      label: Text(syncState.isSyncing ? '同步中...' : '立即同步'),
                    ),
                  ] else ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        '登录后可在多设备间同步账单、资产和标签数据',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey,
                            ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.push('/settings/login'),
                      icon: const Icon(Icons.login),
                      label: const Text('登录 / 注册'),
                    ),
                  ],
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
                onTap: () => _logout(context, ref),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _syncNow(WidgetRef ref) async {
    await ref.read(syncStateProvider.notifier).syncNow();
    await ref.read(syncStateProvider.notifier).refreshPendingCount();
  }

  Future<void> _unlockSync(BuildContext context, WidgetRef ref) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('解锁同步加密'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            labelText: '同步密码',
            border: OutlineInputBorder(),
          ),
          obscureText: true,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('解锁'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) {
      ctrl.dispose();
      return;
    }
    try {
      final auth = ref.read(authServiceProvider);
      final token = await auth.getAccessToken();
      if (token == null) throw Exception('未登录');
      final dio = Dio(BaseOptions(baseUrl: ref.read(serverBaseUrlProvider).value ?? ServerConfig.defaultBaseUrl));
      final res = await dio.get(
        '/auth/sync-salt',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final salt = res.data['salt'] as String?;
      await unlockSyncKeyWithDeps(
        service: ref.read(syncKeyServiceProvider),
        auth: auth,
        syncPassphrase: ctrl.text,
        serverSaltB64: salt,
      );
      ctrl.dispose();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('同步加密已解锁')),
        );
        setState(() {});
      }
    } on Exception catch (e) {
      ctrl.dispose();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('解锁失败: $e')),
        );
      }
    }
  }

  void _logout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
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
