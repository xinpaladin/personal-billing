import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/domain/parser/citic_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  group('CITIC Parser', () {
    late CiticParser parser;
    late ParseResult result;

    setUp(() async {
      parser = CiticParser();
      result = await parser.parse('test/fixtures/citic_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(12000, 0.01));
      expect(b.source, BillSource.citic);
    });

    test('row 1 — starbucks expense', () {
      final b = result.bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(36, 0.01));
      expect(b.counterparty, '星巴克');
    });

    test('row 3 — reimbursement income', () {
      final b = result.bills[3];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(800, 0.01));
    });

    test('canParse detects CITIC headers', () {
      expect(parser.canParse('', ['中信', '收入金额', '支出金额']), isTrue);
    });
  });
}
