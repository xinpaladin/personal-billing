import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/core/exceptions.dart';
import 'package:personal_billing/domain/parser/abc_parser.dart';
import 'package:personal_billing/domain/parser/alipay_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';
import 'package:personal_billing/domain/parser/boc_parser.dart';
import 'package:personal_billing/domain/parser/bocom_parser.dart';
import 'package:personal_billing/domain/parser/citic_parser.dart';
import 'package:personal_billing/domain/parser/icbc_parser.dart';
import 'package:personal_billing/domain/parser/pingan_parser.dart';
import 'package:personal_billing/domain/parser/unionpay_parser.dart';
import 'package:personal_billing/domain/parser/wechat_parser.dart';

void main() {
  late ParserRegistry registry;

  setUp(() {
    registry = ParserRegistry([
      WechatParser(),
      AlipayParser(),
      AbcParser(),
      BocParser(),
      IcbcParser(),
      BocomParser(),
      CiticParser(),
      PinganParser(),
      UnionpayParser(),
    ]);
  });

  Future<ParseResult> parse(String path, BillSource source) {
    return registry.parse(path, source);
  }

  test('manual entry has no file parser', () {
    expect(
      () => parse('test/fixtures/alipay_sample.csv', BillSource.manual),
      throwsA(isA<ParseException>()),
    );
  });

  test('empty file throws', () async {
    const emptyFile = 'test/fixtures/_empty_registry.csv';
    File(emptyFile).writeAsStringSync('');
    addTearDown(() => File(emptyFile).deleteSync());
    expect(
      () => parse(emptyFile, BillSource.alipay),
      throwsA(isA<ParseException>()),
    );
  });

  test('missing required columns throws for every file source', () async {
    const path = 'test/fixtures/_missing_columns.csv';
    File(path).writeAsStringSync('名称,备注\nfoo,bar\n');
    addTearDown(() => File(path).deleteSync());

    for (final source in BillSource.values.where((s) => s != BillSource.manual)) {
      expect(
        () => parse(path, source),
        throwsA(isA<ParseException>()),
        reason: source.name,
      );
    }
  });

  group('golden — alipay_sample.csv', () {
    late ParseResult result;

    setUp(() async {
      result = await parse('test/fixtures/alipay_sample.csv', BillSource.alipay);
    });

    test('parses 6 transactions without row errors', () {
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(6));
    });

    test('row 0 — 拼多多 expense', () {
      final bill = result.bills[0];
      expect(bill.source, BillSource.alipay);
      expect(bill.direction, BillDirection.expense);
      expect(bill.amount, closeTo(29.90, 0.01));
      expect(bill.counterparty, '拼多多');
      expect(bill.description, '日用品-洗衣液');
      expect(bill.status, BillStatus.completed);
      expect(bill.sourceFile, 'alipay_sample.csv');
    });

    test('row 2 — transfer income', () {
      final bill = result.bills[2];
      expect(bill.direction, BillDirection.income);
      expect(bill.amount, closeTo(1200, 0.01));
    });

    test('expenses and incomes', () {
      expect(
        result.bills.where((b) => b.direction == BillDirection.expense),
        hasLength(4),
      );
      expect(
        result.bills.where((b) => b.direction == BillDirection.income),
        hasLength(2),
      );
    });
  });

  group('golden — wechat_sample.csv', () {
    late ParseResult result;

    setUp(() async {
      result = await parse('test/fixtures/wechat_sample.csv', BillSource.wechat);
    });

    test('parses 8 transactions without row errors', () {
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(8));
    });

    test('row 0 — 美团外卖 expense', () {
      final bill = result.bills[0];
      expect(bill.source, BillSource.wechat);
      expect(bill.direction, BillDirection.expense);
      expect(bill.amount, closeTo(38.50, 0.01));
      expect(bill.counterparty, '美团外卖');
      expect(bill.paymentMethod, '零钱');
      expect(bill.sourceFile, 'wechat_sample.csv');
    });

    test('row 2 — transfer income', () {
      final bill = result.bills[2];
      expect(bill.direction, BillDirection.income);
      expect(bill.amount, closeTo(500, 0.01));
      expect(bill.counterparty, '张三');
    });
  });

  group('golden — bank and unionpay samples', () {
    test('abc', () async {
      final result = await parse('test/fixtures/abc_sample.csv', BillSource.abc);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.abc);
      expect(result.bills[0].direction, BillDirection.income);
      expect(result.bills[0].amount, closeTo(15000, 0.01));
      expect(result.bills[1].direction, BillDirection.expense);
      expect(result.bills[1].amount, closeTo(38.50, 0.01));
    });

    test('boc', () async {
      final result = await parse('test/fixtures/boc_sample.csv', BillSource.boc);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].amount, closeTo(20000, 0.01));
      expect(result.bills[2].direction, BillDirection.expense);
      expect(result.bills[2].amount, closeTo(4500, 0.01));
    });

    test('icbc', () async {
      final result = await parse('test/fixtures/icbc_sample.csv', BillSource.icbc);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.icbc);
      expect(result.bills[0].amount, closeTo(12000, 0.01));
    });

    test('bocom', () async {
      final result = await parse('test/fixtures/bocom_sample.csv', BillSource.bocom);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.bocom);
      expect(result.bills[0].amount, closeTo(15000, 0.01));
      expect(result.bills[1].counterparty, '美团外卖');
      expect(result.bills[2].amount, closeTo(3000, 0.01));
    });

    test('citic', () async {
      final result = await parse('test/fixtures/citic_sample.csv', BillSource.citic);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.citic);
      expect(result.bills[0].amount, closeTo(12000, 0.01));
      expect(result.bills[1].counterparty, '星巴克');
      expect(result.bills[3].amount, closeTo(800, 0.01));
    });

    test('pingan', () async {
      final result = await parse('test/fixtures/pingan_sample.csv', BillSource.pingan);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.pingan);
      expect(result.bills[0].amount, closeTo(18000, 0.01));
      expect(result.bills[1].amount, closeTo(52, 0.01));
      expect(result.bills[3].counterparty, '张三还款');
    });

    test('unionpay', () async {
      final result =
          await parse('test/fixtures/unionpay_sample.csv', BillSource.unionpay);
      expect(result.errors, isEmpty);
      expect(result.bills, hasLength(4));
      expect(result.bills[0].source, BillSource.unionpay);
      expect(result.bills[0].amount, closeTo(5000, 0.01));
      expect(result.bills[1].counterparty, '美团外卖');
      expect(result.bills[2].amount, closeTo(35.50, 0.01));
    });
  });
}
