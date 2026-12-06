import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:personal_billing/domain/pdf/pdf_password_store.dart';

class MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  test('save and read use the pdf-open key', () async {
    final storage = MockSecureStorage();
    when(() => storage.read(key: 'pdf-open:abc')).thenAnswer((_) async => null);
    when(() => storage.write(key: 'pdf-open:abc', value: 'secret'))
        .thenAnswer((_) async {});
    final store = SecurePdfPasswordStore(storage: storage);

    expect(await store.read('abc'), isNull);
    await store.save('abc', 'secret');

    verify(() => storage.write(key: 'pdf-open:abc', value: 'secret')).called(1);
  });

  test('read returns the stored password', () async {
    final storage = MockSecureStorage();
    when(() => storage.read(key: 'pdf-open:abc'))
        .thenAnswer((_) async => 'secret');
    final store = SecurePdfPasswordStore(storage: storage);

    expect(await store.read('abc'), 'secret');
  });
}
