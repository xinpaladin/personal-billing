import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/domain/parser/unionpay_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  group('UnionPay Parser', () {
    late UnionpayParser parser;
    late ParseResult result;

    setUp(() async {
      parser = UnionpayParser();
      result = await parser.parse('test/fixtures/unionpay_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(5000, 0.01));
      expect(b.source, BillSource.unionpay);
    });

    test('row 1 — meituan expense', () {
      final b = result.bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(42, 0.01));
      expect(b.counterparty, '美团外卖');
    });

    test('row 2 — didi expense', () {
      final b = result.bills[2];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(35.50, 0.01));
    });

    test('canParse detects UnionPay headers', () {
      expect(parser.canParse('', ['云闪付', '收支方向']), isTrue);
    });
  });
}
