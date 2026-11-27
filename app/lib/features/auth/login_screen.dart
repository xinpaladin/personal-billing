import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/providers/auth_provider.dart';
import '../../domain/providers/sync_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _syncPassCtrl = TextEditingController();
  final _syncPassConfirmCtrl = TextEditingController();
  var _isRegister = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _syncPassCtrl.dispose();
    _syncPassConfirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final syncPass = _syncPassCtrl.text;
    if (email.isEmpty || password.isEmpty || syncPass.isEmpty) return;
    if (_isRegister && syncPass != _syncPassConfirmCtrl.text) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('两次同步密码不一致')),
        );
      }
      return;
    }

    final notifier = ref.read(authStateProvider.notifier);
    try {
      if (_isRegister) {
        await notifier.register(
          email: email,
          password: password,
          syncPassphrase: syncPass,
        );
      } else {
        await notifier.login(
          email: email,
          password: password,
          syncPassphrase: syncPass,
        );
      }
      if (!mounted) return;
      final loggedIn =
          ref.read(authStateProvider).status == AuthStatus.loggedIn;
      if (loggedIn) {
        await ref.read(syncStateProvider.notifier).syncNow();
      }
      if (loggedIn && context.mounted) context.pop();
    } on Exception {
      // Error is already set in state
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isLoading = authState.status == AuthStatus.loggingIn;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isRegister ? '注册' : '登录'),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _emailCtrl,
              decoration: const InputDecoration(
                labelText: '邮箱',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autocorrect: false,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordCtrl,
              decoration: const InputDecoration(
                labelText: '账号密码',
                prefixIcon: Icon(Icons.lock_outlined),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _syncPassCtrl,
              decoration: const InputDecoration(
                labelText: '同步密码',
                helperText: '用于加密云端数据，请牢记；多设备需使用相同同步密码',
                prefixIcon: Icon(Icons.vpn_key_outlined),
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              textInputAction: TextInputAction.next,
            ),
            if (_isRegister) ...[
              const SizedBox(height: 16),
              TextField(
                controller: _syncPassConfirmCtrl,
                decoration: const InputDecoration(
                  labelText: '确认同步密码',
                  prefixIcon: Icon(Icons.vpn_key_outlined),
                  border: OutlineInputBorder(),
                ),
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            ],
            if (authState.errorMessage != null) ...[
              const SizedBox(height: 16),
              Text(
                authState.errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: isLoading ? null : _submit,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(_isRegister ? '注册' : '登录'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => setState(() => _isRegister = !_isRegister),
              child: Text(_isRegister ? '已有账号？去登录' : '没有账号？去注册'),
            ),
          ],
        ),
      ),
    );
  }
}
