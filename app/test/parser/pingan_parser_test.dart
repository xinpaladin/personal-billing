import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/domain/parser/pingan_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  group('PingAn Parser', () {
    late PinganParser parser;
    late ParseResult result;

    setUp(() async {
      parser = PinganParser();
      result = await parser.parse('test/fixtures/pingan_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(18000, 0.01));
      expect(b.source, BillSource.pingan);
    });

    test('row 1 — eleme expense', () {
      final b = result.bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(52, 0.01));
    });

    test('row 3 — repayment income', () {
      final b = result.bills[3];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(500, 0.01));
      expect(b.counterparty, '张三还款');
    });

    test('canParse detects PingAn headers', () {
      expect(parser.canParse('', ['平安', '收入', '支出']), isTrue);
    });
  });
}
