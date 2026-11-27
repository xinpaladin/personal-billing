import 'package:flutter_test/flutter_test.dart';

import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/domain/parser/abc_parser.dart';
import 'package:personal_billing/domain/parser/boc_parser.dart';
import 'package:personal_billing/domain/parser/icbc_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  group('ABC Parser', () {
    late AbcParser parser;
    late ParseResult result;

    setUp(() async {
      parser = AbcParser();
      result = await parser.parse('test/fixtures/abc_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(15000, 0.01));
      expect(b.counterparty, '张三');
      expect(b.description, '工资发放');
    });

    test('row 1 — meituan expense', () {
      final b = result.bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(38.50, 0.01));
      expect(b.counterparty, '美团外卖');
    });

    test('canParse detects ABC headers', () {
      expect(
        parser.canParse('', ['交易日期', '收入金额', '支出金额', '对方户名']),
        isTrue,
      );
      expect(
        parser.canParse('', ['交易日期', '收入金额', '支出金额', '交易行名']),
        isTrue,
      );
    });
  });

  group('BOC Parser', () {
    late BocParser parser;
    late ParseResult result;

    setUp(() async {
      parser = BocParser();
      result = await parser.parse('test/fixtures/boc_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      final b = result.bills[0];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(20000, 0.01));
    });

    test('row 2 — rent expense', () {
      final b = result.bills[2];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(4500, 0.01));
    });

    test('canParse detects BOC', () {
      final ok =
          parser.canParse('', ['中行']) || parser.canParse('', ['摘要', '交易地点']);
      expect(ok, isTrue);
    });
  });

  group('ICBC Parser', () {
    late IcbcParser parser;
    late ParseResult result;

    setUp(() async {
      parser = IcbcParser();
      result = await parser.parse('test/fixtures/icbc_sample.csv');
    });

    test('parses 4 transactions', () {
      expect(result.bills.length, 4);
      expect(result.errors, isEmpty);
    });

    test('row 0 — salary income', () {
      expect(result.bills[0].direction, BillDirection.income);
      expect(result.bills[0].amount, closeTo(12000, 0.01));
    });

    test('canParse detects ICBC', () {
      final ok =
          parser.canParse('', ['工行']) || parser.canParse('', ['摘要', '交易场所']);
      expect(ok, isTrue);
    });
  });
}
