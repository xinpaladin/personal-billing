import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/parser/wechat_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';

void main() {
  late WechatParser parser;
  const fixturePath = 'test/fixtures/wechat_sample.csv';

  setUp(() {
    parser = WechatParser();
  });

  test('canParse returns true for WeChat CSV headers', () {
    final headers = [
      '交易时间',
      '交易类型',
      '交易对方',
      '商品',
      '收/支',
      '金额(元)',
      '支付方式',
      '当前状态',
      '交易单号',
      '商户单号',
      '备注',
    ];
    expect(parser.canParse(fixturePath, headers), isTrue);
  });

  test('canParse returns true when "微信" in headers', () {
    expect(parser.canParse('', ['微信支付账单']), isTrue);
  });

  test('canParse returns false for non-WeChat headers', () {
    expect(parser.canParse('', ['名称', '日期', '价格']), isFalse);
  });

  test('source returns wechat', () {
    expect(parser.source, BillSource.wechat);
  });

  group('golden — wechat_sample.csv', () {
    late List<UnifiedBill> bills;
    late ParseResult result;

    setUp(() async {
      result = await parser.parse(fixturePath);
      bills = result.bills;
    });

    test('no parse errors', () {
      expect(result.errors, isEmpty);
    });

    test('parses 8 transactions', () {
      expect(bills.length, 8);
    });

    test('row 0 — 美团外卖 expense ¥38.50', () {
      final b = bills[0];
      expect(b.source, BillSource.wechat);
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(38.50, 0.01));
      expect(b.description, '午餐外卖配送费');
      expect(b.counterparty, '美团外卖');
      expect(b.paymentMethod, '零钱');
      expect(b.status, BillStatus.completed);
    });

    test('row 1 — 滴滴出行 expense ¥89.00', () {
      final b = bills[1];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(89.00, 0.01));
      expect(b.counterparty, '滴滴出行');
      expect(b.paymentMethod, contains('招商银行储蓄卡'));
    });

    test('row 2 — 转账 income ¥500.00', () {
      final b = bills[2];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(500.00, 0.01));
      expect(b.counterparty, '张三');
      expect(b.description, '微信转账');
    });

    test('row 3 — 京东 expense ¥299.00', () {
      final b = bills[3];
      expect(b.direction, BillDirection.expense);
      expect(b.amount, closeTo(299.00, 0.01));
      expect(b.counterparty, '京东商城');
      expect(b.description, '蓝牙耳机');
      expect(b.paymentMethod, '零钱通');
    });

    test('row 7 — 红包退款 income ¥88.00', () {
      final b = bills[7];
      expect(b.direction, BillDirection.income);
      expect(b.amount, closeTo(88.00, 0.01));
      expect(b.counterparty, '李四');
    });

    test('all bills have referenceNo', () {
      for (final b in bills) {
        expect(b.referenceNo, isNotNull);
        expect(b.referenceNo, isNotEmpty);
      }
    });

    test('all bills have createdAt/updatedAt', () {
      for (final b in bills) {
        expect(b.createdAt, isNotNull);
        expect(b.updatedAt, isNotNull);
      }
    });

    test('all bills reference source file', () {
      for (final b in bills) {
        expect(b.sourceFile, 'wechat_sample.csv');
      }
    });
  });

  test('throws on empty file', () async {
    const emptyFile = 'test/fixtures/_empty.csv';
    File(emptyFile).writeAsStringSync('');
    addTearDown(() => File(emptyFile).deleteSync());
    expect(
        () async => await parser.parse(emptyFile), throwsA(isA<Exception>()));
  });
}
