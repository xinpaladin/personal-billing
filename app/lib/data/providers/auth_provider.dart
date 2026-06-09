import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/auth_service.dart';
import '../services/sync_service.dart';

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

final authServiceProvider = Provider<AuthService>((ref) {
  const baseUrl = String.fromEnvironment('SERVER_URL',
      defaultValue: 'http://10.0.2.2:8000');
  return AuthService(baseUrl: baseUrl);
});

final syncServiceProvider = Provider<SyncService>((ref) {
  final authService = ref.watch(authServiceProvider);
  const baseUrl = String.fromEnvironment('SERVER_URL',
      defaultValue: 'http://10.0.2.2:8000');
  return SyncService(baseUrl: baseUrl, authService: authService);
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
    state = const AuthState(status: AuthStatus.loggedOut);
  }
}
