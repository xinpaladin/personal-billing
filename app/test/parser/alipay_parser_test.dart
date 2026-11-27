import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/parser/alipay_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  late AlipayParser parser;
  const fixturePath = 'test/fixtures/alipay_sample.csv';

  setUp(() {
    parser = AlipayParser();
  });

  test('canParse returns true for Alipay CSV headers', () {
    final headers = [
      '交易号',
      '商家订单号',
      '交易创建时间',
      '付款时间',
      '最近修改时间',
      '交易来源地',
      '类型',
      '交易对方',
      '商品名称',
      '金额',
      '收/支',
      '交易状态',
      '服务费',
      '成功退款',
      '备注',
      '资金状态',
    ];
    expect(parser.canParse(fixturePath, headers), isTrue);
  });

  test('canParse with 交易号+交易对方 returns true', () {
    expect(parser.canParse('', ['交易号', '交易对方']), isTrue);
  });

  test('canParse returns false for non-Alipay headers', () {
    expect(parser.canParse('', ['名称', '日期']), isFalse);
  });

  test('source returns alipay', () {
    expect(parser.source, BillSource.alipay);
  });

  group('golden — alipay_sample.csv', () {
    late List<UnifiedBill> bills;
    late ParseResult result;

    setUp(() async {
      result = await parser.parse(fixturePath);
      bills = result.bills;
    });

    test('no parse errors', () {
      expect(result.errors, isEmpty);
    });

    test('parses 6 transactions', () {
      expect(bills.length, 6);
    });

    test('row 0 — 拼多多 expense ¥29.90', () {
      final b = bills[0];
      expect(b.source, BillSource.alipay);
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(29.90, 0.01));
      expect(b.counterparty, '拼多多');
      expect(b.description, '日用品-洗衣液');
      expect(b.status, BillStatus.completed);
    });

    test('row 1 — 饿了么外卖 expense ¥25.00', () {
      final b = bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(25.00, 0.01));
      expect(b.counterparty, '饿了么外卖');
      expect(b.description, '午餐-盖浇饭');
    });

    test('row 2 — 转账 income ¥1200.00', () {
      final b = bills[2];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(1200.00, 0.01));
      expect(b.description, '转账-收款');
    });

    test('row 3 — 盒马鲜生 expense ¥156.30', () {
      final b = bills[3];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(156.30, 0.01));
      expect(b.counterparty, '盒马鲜生');
      expect(b.description, '生鲜-水果蔬菜');
    });

    test('row 5 — 退款 income ¥66.66', () {
      final b = bills[5];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(66.66, 0.01));
      expect(b.description, '转账-退款');
    });

    test('all bills have referenceNo', () {
      for (final b in bills) {
        expect(b.referenceNo, isNotNull);
        expect(b.referenceNo, isNotEmpty);
      }
    });

    test('all bills reference source file', () {
      for (final b in bills) {
        expect(b.sourceFile, 'alipay_sample.csv');
      }
    });

    test('expenses count = 4, income count = 2', () {
      final expenses = bills.where((b) => b.direction == BillDirection.expense);
      final incomes = bills.where((b) => b.direction == BillDirection.income);
      expect(expenses.length, 4);
      expect(incomes.length, 2);
    });
  });

  test('throws on empty file', () async {
    const emptyFile = 'test/fixtures/_empty_alipay.csv';
    File(emptyFile).writeAsStringSync('');
    addTearDown(() => File(emptyFile).deleteSync());
    expect(
        () async => await parser.parse(emptyFile), throwsA(isA<Exception>()));
  });
}
