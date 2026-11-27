import 'package:riverpod/riverpod.dart';

import '../../core/server_config.dart';

final serverBaseUrlProvider =
    AsyncNotifierProvider<ServerBaseUrlNotifier, String>(
  ServerBaseUrlNotifier.new,
);

class ServerBaseUrlNotifier extends AsyncNotifier<String> {
  @override
  Future<String> build() => ServerConfig.loadBaseUrl();

  Future<void> setBaseUrl(String url) async {
    await ServerConfig.saveBaseUrl(url);
    state = AsyncData(await ServerConfig.loadBaseUrl());
  }
}
