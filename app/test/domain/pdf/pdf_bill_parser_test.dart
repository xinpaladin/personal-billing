import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/core/exceptions.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_opener.dart';

class _FixedParser implements PdfBillParser {
  @override
  BillSource get source => BillSource.alipay;

  @override
  ParseResult parse(String text, String fileName) {
    return ParseResult(bills: const [], errors: [
      ParseError(rowIndex: 0, message: text, rawRow: fileName),
    ]);
  }
}

void main() {
  test('missing source says the source cannot parse PDF', () {
    final registry = PdfParserRegistry(const []);
    expect(
      () => registry.parse(
        const PdfOpened('hello', encrypted: false),
        BillSource.wechat,
        'a.pdf',
      ),
      throwsA(
        isA<ParseException>().having(
          (e) => e.message,
          'message',
          '该来源暂不能解析 PDF',
        ),
      ),
    );
  });

  test('registered source receives the opened text and file name', () {
    final registry = PdfParserRegistry([_FixedParser()]);
    final result = registry.parse(
      const PdfOpened('hello', encrypted: false),
      BillSource.alipay,
      'a.pdf',
    );
    expect(result.errors.single.message, 'hello');
    expect(result.errors.single.rawRow, 'a.pdf');
  });
}
