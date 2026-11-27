import 'package:shared_preferences/shared_preferences.dart';

/// API base URL for local Docker / dev server.
class ServerConfig {
  static const defaultBaseUrl = 'http://127.0.0.1:8000';
  static const prefsKey = 'server_base_url';

  static Future<String> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(prefsKey) ?? defaultBaseUrl;
  }

  static Future<void> saveBaseUrl(String url) async {
    final normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, normalized);
  }
}
