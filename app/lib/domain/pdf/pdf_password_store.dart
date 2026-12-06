import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract class PdfPasswordStore {
  Future<String?> read(String fileHash);
  Future<void> save(String fileHash, String password);
}

class SecurePdfPasswordStore implements PdfPasswordStore {
  final FlutterSecureStorage _storage;

  SecurePdfPasswordStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static String keyFor(String fileHash) => 'pdf-open:$fileHash';

  @override
  Future<String?> read(String fileHash) {
    return _storage.read(key: keyFor(fileHash));
  }

  @override
  Future<void> save(String fileHash, String password) {
    return _storage.write(key: keyFor(fileHash), value: password);
  }
}
