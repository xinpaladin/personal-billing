import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/domain/parser/bocom_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  group('BoCom Parser', () {
    late BocomParser parser;
    late ParseResult result;

    setUp(() async {
      parser = BocomParser();
      result = await parser.parse('test/fixtures/bocom_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(15000, 0.01));
      expect(b.source, BillSource.bocom);
    });

    test('row 1 — meituan expense', () {
      final b = result.bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(45, 0.01));
      expect(b.counterparty, '美团外卖');
    });

    test('row 2 — rent income', () {
      final b = result.bills[2];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(3000, 0.01));
    });

    test('canParse detects BoCom headers', () {
      expect(parser.canParse('', ['交', '收入金额', '支出金额']), isTrue);
    });
  });
}
