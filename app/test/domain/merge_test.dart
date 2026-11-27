import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/merge/merge_detector.dart';

UnifiedBill _bill({
  required String id,
  String? referenceNo,
  double amount = 100,
  String? counterparty,
  DateTime? transactionAt,
}) {
  final at = transactionAt ?? DateTime(2025, 6, 1, 12, 0);
  return UnifiedBill(
    id: id,
    source: BillSource.alipay,
    direction: BillDirection.expense,
    amount: amount,
    transactionAt: at,
    description: 'test',
    counterparty: counterparty,
    referenceNo: referenceNo,
    createdAt: at,
    updatedAt: at,
  );
}

void main() {
  test('auto merge: same refNo, amount, time < 1min', () {
    final a = _bill(
      id: 'a',
      referenceNo: 'REF001',
      amount: 50,
      transactionAt: DateTime(2025, 6, 1, 12, 0),
    );
    final b = _bill(
      id: 'b',
      referenceNo: 'REF001',
      amount: 50,
      transactionAt: DateTime(2025, 6, 1, 12, 0, 30),
    );
    expect(classifyMergePair(a, b), MergeConfidence.auto);
  });

  test('suggested merge: same amount, similar counterparty, < 1h', () {
    final a = _bill(
      id: 'a',
      amount: 88,
      counterparty: '美团外卖',
      transactionAt: DateTime(2025, 6, 1, 12, 0),
    );
    final b = _bill(
      id: 'b',
      amount: 88,
      counterparty: '美团',
      transactionAt: DateTime(2025, 6, 1, 12, 30),
    );
    expect(classifyMergePair(a, b), MergeConfidence.suggested);
  });

  test('independent: different refNo and amount', () {
    final a = _bill(id: 'a', referenceNo: 'R1', amount: 10);
    final b = _bill(id: 'b', referenceNo: 'R2', amount: 20);
    expect(classifyMergePair(a, b), MergeConfidence.independent);
  });

  test('independent: time diff > 24h', () {
    final a = _bill(
      id: 'a',
      amount: 100,
      counterparty: '美团',
      transactionAt: DateTime(2025, 6, 1),
    );
    final b = _bill(
      id: 'b',
      amount: 100,
      counterparty: '美团',
      transactionAt: DateTime(2025, 6, 3),
    );
    expect(classifyMergePair(a, b), MergeConfidence.independent);
  });

  test('findMergeCandidates returns only non-independent pairs', () {
    final bills = [
      _bill(id: 'a', referenceNo: 'REF', amount: 30,
          transactionAt: DateTime(2025, 6, 1, 10)),
      _bill(id: 'b', referenceNo: 'REF', amount: 30,
          transactionAt: DateTime(2025, 6, 1, 10, 0, 20)),
      _bill(id: 'c', referenceNo: 'OTHER', amount: 99),
    ];
    final candidates = findMergeCandidates(bills);
    expect(candidates.length, 1);
    expect(candidates.first.confidence, MergeConfidence.auto);
  });
}
