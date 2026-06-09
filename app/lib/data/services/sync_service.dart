import 'package:dio/dio.dart';
import 'auth_service.dart';

class SyncChange {
  final String tableName;
  final String recordId;
  final String action;
  final String payload;
  final String? clientTs;

  const SyncChange({
    required this.tableName,
    required this.recordId,
    required this.action,
    required this.payload,
    this.clientTs,
  });

  Map<String, dynamic> toJson() => {
        'table_name': tableName,
        'record_id': recordId,
        'action': action,
        'payload': payload,
        'client_ts': clientTs,
      };
}

class SyncChangeWithTs {
  final String tableName;
  final String recordId;
  final String action;
  final String payload;
  final DateTime? clientTs;
  final DateTime serverTs;

  const SyncChangeWithTs({
    required this.tableName,
    required this.recordId,
    required this.action,
    required this.payload,
    this.clientTs,
    required this.serverTs,
  });

  factory SyncChangeWithTs.fromJson(Map<String, dynamic> json) {
    return SyncChangeWithTs(
      tableName: json['table_name'],
      recordId: json['record_id'],
      action: json['action'],
      payload: json['payload'],
      clientTs: json['client_ts'] != null
          ? DateTime.parse(json['client_ts'])
          : null,
      serverTs: DateTime.parse(json['server_ts']),
    );
  }
}

class SyncService {
  final Dio _dio;
  final AuthService _authService;

  SyncService({required String baseUrl, required AuthService authService})
      : _dio = Dio(BaseOptions(
          baseUrl: baseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 30),
          headers: {'Content-Type': 'application/json'},
        )),
        _authService = authService {
    _dio.interceptors.add(_AuthInterceptor(authService));
  }

  Future<String> push({
    required String deviceId,
    required List<SyncChange> changes,
  }) async {
    final res = await _dio.post('/sync/push', data: {
      'device_id': deviceId,
      'changes': changes.map((c) => c.toJson()).toList(),
    });
    return res.data['server_ts'];
  }

  Future<List<SyncChangeWithTs>> pull({required String since}) async {
    final res = await _dio.get('/sync/pull', queryParameters: {
      'since': since,
    });
    final list = res.data['changes'] as List<dynamic>;
    return list
        .map((e) => SyncChangeWithTs.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

class _AuthInterceptor extends Interceptor {
  final AuthService _authService;

  _AuthInterceptor(this._authService);

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _authService.getAccessToken();
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode == 401) {
      try {
        final result = await _authService.refresh();
        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer ${result.accessToken}';
        final retryResponse = await Dio().fetch(opts);
        handler.resolve(retryResponse);
        return;
      } on Exception {
        // Refresh failed, let 401 propagate
      }
    }
    handler.next(err);
  }
}
