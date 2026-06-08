import 'package:flutter_test/flutter_test.dart';

import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/tagger/tag_engine.dart';

void main() {
  late TagEngine engine;

  setUp(() {
    engine = TagEngine.createDefault();
  });

  UnifiedBill _bill({
    required String description,
    String counterparty = '',
    BillDirection direction = BillDirection.expense,
    double amount = 100.0,
  }) {
    final now = DateTime.now();
    return UnifiedBill(
      id: 'test',
      source: BillSource.wechat,
      direction: direction,
      amount: amount,
      transactionAt: now,
      description: description,
      counterparty: counterparty.isEmpty ? null : counterparty,
      createdAt: now,
      updatedAt: now,
    );
  }

  test('tag 外卖 as 餐饮', () {
    final tags = engine.suggestTags(_bill(description: '美团外卖配送费'));
    expect(tags, contains('餐饮'));
  });

  test('tag 滴滴 as 交通', () {
    final tags = engine.suggestTags(_bill(description: '滴滴出行快车'));
    expect(tags, contains('交通'));
  });

  test('tag 淘宝 as 购物', () {
    final tags = engine.suggestTags(
        _bill(description: '订单支付', counterparty: '淘宝网'));
    expect(tags, contains('购物'));
  });

  test('tag 工资 as 工资 (income + min)', () {
    final tags = engine.suggestTags(_bill(
        description: '工资发放', direction: BillDirection.income, amount: 15000));
    expect(tags, contains('工资'));
  });

  test('small income not tagged 工资', () {
    final tags = engine.suggestTags(_bill(
        description: '工资补贴', direction: BillDirection.income, amount: 50));
    expect(tags, isNot(contains('工资')));
  });

  test('tag 话费 as 通讯', () {
    final tags = engine.suggestTags(_bill(description: '话费充值'));
    expect(tags, contains('通讯'));
  });

  test('tag 药品 as 医疗', () {
    final tags = engine.suggestTags(_bill(description: '药房购药'));
    expect(tags, contains('医疗'));
  });

  test('refund tagged as 退款', () {
    final tags = engine.suggestTags(
        _bill(description: '退货退款', direction: BillDirection.income));
    expect(tags, contains('退款'));
  });

  test('multiple matching rules', () {
    final tags = engine.suggestTags(
        _bill(description: '酒店住宿', counterparty: '美团'));
    expect(tags, containsAll(['餐饮', '娱乐']));
  });
}
