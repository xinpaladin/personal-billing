import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:personal_billing/domain/pdf/pdf_opener.dart';

void main() {
  late PdfOpener opener;
  late String dir;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    await pdfrxFlutterInitialize();
    dir = '${Directory.current.path}/test/fixtures/pdf';
  });

  setUp(() {
    opener = PdfrxPdfOpener();
  });

  test('plain pdf returns text and is not encrypted', () async {
    final result = await opener.open('$dir/plain.pdf');
    expect(result, isA<PdfOpened>());
    final opened = result as PdfOpened;
    expect(opened.text.contains('Hello PDF'), isTrue);
    expect(opened.encrypted, isFalse);
  });

  test('encrypted pdf without a password needs one', () async {
    final result = await opener.open('$dir/encrypted.pdf');
    expect(result, isA<PdfNeedsPassword>());
  });

  test('wrong password is reported without the password text', () async {
    final result = await opener.open('$dir/encrypted.pdf', password: 'wrong');
    expect(result, isA<PdfWrongPassword>());
    expect(result.toString().contains('wrong'), isFalse);
  });

  test('correct password returns text and marks encrypted', () async {
    final result = await opener.open(
      '$dir/encrypted.pdf',
      password: 'test-pdf-password',
    );
    final opened = result as PdfOpened;
    expect(opened.text.contains('Hello PDF'), isTrue);
    expect(opened.encrypted, isTrue);
    expect(opened.text.contains('test-pdf-password'), isFalse);
  });

  test('pdf with no text layer is PdfNoText', () async {
    final result = await opener.open('$dir/no_text.pdf');
    expect(result, isA<PdfNoText>());
    expect((result as PdfNoText).encrypted, isFalse);
  });
}
