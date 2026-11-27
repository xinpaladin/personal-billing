import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/server_config.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';
import 'server_config_provider.dart';
import 'sync_key_provider.dart';

enum AuthStatus { unknown, loggedOut, loggingIn, loggedIn, error }

class AuthState {
  final AuthStatus status;
  final String? deviceId;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.deviceId,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    String? deviceId,
    bool clearDeviceId = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      deviceId: clearDeviceId ? null : (deviceId ?? this.deviceId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

String _resolveBaseUrl(Ref ref) {
  return ref.watch(serverBaseUrlProvider).value ?? ServerConfig.defaultBaseUrl;
}

final authServiceProvider = Provider<AuthService>((ref) {
  ref.watch(serverBaseUrlProvider);
  return AuthService(baseUrl: _resolveBaseUrl(ref));
});

final syncServiceProvider = Provider<SyncService>((ref) {
  ref.watch(serverBaseUrlProvider);
  final authService = ref.watch(authServiceProvider);
  return SyncService(baseUrl: _resolveBaseUrl(ref), authService: authService);
});

final authStateProvider =
    NotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<void> checkLoginStatus() async {
    final authService = ref.read(authServiceProvider);
    final isLoggedIn = await authService.isLoggedIn;
    if (isLoggedIn) {
      final deviceId = await authService.getDeviceId();
      state = AuthState(
        status: AuthStatus.loggedIn,
        deviceId: deviceId,
      );
    } else {
      state = const AuthState(status: AuthStatus.loggedOut);
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String syncPassphrase,
  }) async {
    state = state.copyWith(status: AuthStatus.loggingIn, clearError: true);
    try {
      final authService = ref.read(authServiceProvider);
      final result = await authService.register(
        email: email,
        password: password,
        deviceName: Platform.localHostname,
        platform: Platform.operatingSystem,
      );
      await unlockSyncKey(
        ref,
        syncPassphrase: syncPassphrase,
        serverSaltB64: result.syncKeySalt,
      );
      state = AuthState(
        status: AuthStatus.loggedIn,
        deviceId: result.deviceId,
      );
    } on Exception catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> login({
    required String email,
    required String password,
    required String syncPassphrase,
  }) async {
    state = state.copyWith(status: AuthStatus.loggingIn, clearError: true);
    try {
      final authService = ref.read(authServiceProvider);
      final result = await authService.login(
        email: email,
        password: password,
        deviceName: Platform.localHostname,
        platform: Platform.operatingSystem,
      );
      await unlockSyncKey(
        ref,
        syncPassphrase: syncPassphrase,
        serverSaltB64: result.syncKeySalt,
      );
      state = AuthState(
        status: AuthStatus.loggedIn,
        deviceId: result.deviceId,
      );
    } on Exception catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    final authService = ref.read(authServiceProvider);
    await authService.logout();
    await ref.read(syncKeyServiceProvider).clear();
    state = const AuthState(status: AuthStatus.loggedOut);
  }
}
