import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthResult {
  final String accessToken;
  final String refreshToken;
  final String deviceId;
  final String? syncKeySalt;

  const AuthResult({
    required this.accessToken,
    required this.refreshToken,
    required this.deviceId,
    this.syncKeySalt,
  });
}

class AuthService {
  final Dio _dio;
  final FlutterSecureStorage _storage;
  static const _accessKey = 'auth_access_token';
  static const _refreshKey = 'auth_refresh_token';
  static const _deviceIdKey = 'auth_device_id';

  AuthService({required String baseUrl})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
          headers: {'Content-Type': 'application/json'},
        )),
        _storage = const FlutterSecureStorage();

  Future<AuthResult> register({
    required String email,
    required String password,
    required String deviceName,
    required String platform,
  }) async {
    final res = await _dio.post('/auth/register', data: {
      'email': email,
      'password': password,
      'device_name': deviceName,
      'platform': platform,
    });
    final result = AuthResult(
      accessToken: res.data['access_token'],
      refreshToken: res.data['refresh_token'],
      deviceId: res.data['device_id'],
      syncKeySalt: res.data['sync_key_salt'] as String?,
    );
    await _saveTokens(result);
    return result;
  }

  Future<AuthResult> login({
    required String email,
    required String password,
    required String deviceName,
    required String platform,
  }) async {
    final res = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
      'device_name': deviceName,
      'platform': platform,
    });
    final result = AuthResult(
      accessToken: res.data['access_token'],
      refreshToken: res.data['refresh_token'],
      deviceId: res.data['device_id'],
      syncKeySalt: res.data['sync_key_salt'] as String?,
    );
    await _saveTokens(result);
    return result;
  }

  Future<AuthResult> refresh() async {
    final oldRefresh = await _storage.read(key: _refreshKey);
    if (oldRefresh == null) throw Exception('No refresh token');

    final res = await _dio.post('/auth/refresh', data: {
      'refresh_token': oldRefresh,
    });
    final result = AuthResult(
      accessToken: res.data['access_token'],
      refreshToken: res.data['refresh_token'],
      deviceId: res.data['device_id'],
    );
    await _saveTokens(result);
    return result;
  }

  Future<void> logout() async {
    final rt = await _storage.read(key: _refreshKey);
    if (rt != null) {
      try {
        await _dio.post('/auth/logout', data: {'refresh_token': rt});
      } on Exception {
        // Proceed with local logout regardless
      }
    }
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _deviceIdKey);
  }

  Future<String?> getAccessToken() => _storage.read(key: _accessKey);
  Future<String?> getRefreshToken() => _storage.read(key: _refreshKey);
  Future<String?> getDeviceId() => _storage.read(key: _deviceIdKey);
  Future<bool> get isLoggedIn async =>
      await _storage.read(key: _accessKey) != null;

  Future<void> putSyncKeySalt(String saltB64) async {
    final token = await getAccessToken();
    if (token == null) throw Exception('Not logged in');
    await _dio.put(
      '/auth/sync-salt',
      data: {'salt': saltB64},
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
  }

  Future<void> _saveTokens(AuthResult result) async {
    await _storage.write(key: _accessKey, value: result.accessToken);
    await _storage.write(key: _refreshKey, value: result.refreshToken);
    await _storage.write(key: _deviceIdKey, value: result.deviceId);
  }
}
