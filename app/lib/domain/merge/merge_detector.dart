import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';

enum MergeConfidence { auto, suggested, independent }

class MergeCandidate {
  final UnifiedBill a;
  final UnifiedBill b;
  final MergeConfidence confidence;
  final String reason;

  const MergeCandidate({
    required this.a,
    required this.b,
    required this.confidence,
    required this.reason,
  });
}

const _amountEpsilon = 0.01;

/// Classify whether two bills are merge candidates per architecture §8.
MergeConfidence classifyMergePair(UnifiedBill a, UnifiedBill b) {
  if (a.id == b.id) return MergeConfidence.independent;

  final timeDiff = a.transactionAt.difference(b.transactionAt).abs();

  final refA = a.referenceNo?.trim();
  final refB = b.referenceNo?.trim();
  if (refA != null &&
      refA.isNotEmpty &&
      refB != null &&
      refB.isNotEmpty &&
      refA == refB &&
      (a.amount - b.amount).abs() < _amountEpsilon &&
      timeDiff.inMinutes < 1) {
    return MergeConfidence.auto;
  }

  if ((a.amount - b.amount).abs() < _amountEpsilon &&
      timeDiff.inHours < 1 &&
      _similarCounterparty(a.counterparty, b.counterparty)) {
    return MergeConfidence.suggested;
  }

  if (refA != null &&
      refB != null &&
      refA.isNotEmpty &&
      refB.isNotEmpty &&
      refA != refB) {
    return MergeConfidence.independent;
  }

  if ((a.amount - b.amount).abs() >= _amountEpsilon) {
    return MergeConfidence.independent;
  }

  if (timeDiff.inHours >= 24) {
    return MergeConfidence.independent;
  }

  return MergeConfidence.independent;
}

/// Find all merge candidate pairs in [bills], excluding independent pairs.
List<MergeCandidate> findMergeCandidates(List<UnifiedBill> bills) {
  final results = <MergeCandidate>[];
  for (var i = 0; i < bills.length; i++) {
    for (var j = i + 1; j < bills.length; j++) {
      final confidence = classifyMergePair(bills[i], bills[j]);
      if (confidence == MergeConfidence.independent) continue;
      results.add(MergeCandidate(
        a: bills[i],
        b: bills[j],
        confidence: confidence,
        reason: _reasonFor(confidence),
      ));
    }
  }
  return results;
}

String _reasonFor(MergeConfidence c) => switch (c) {
      MergeConfidence.auto => '相同交易单号、金额且时间差 < 1 分钟',
      MergeConfidence.suggested => '相同金额、相似交易对方且时间差 < 1 小时',
      MergeConfidence.independent => '',
    };

bool _similarCounterparty(String? a, String? b) {
  if (a == null || b == null) return false;
  final na = a.trim().toLowerCase();
  final nb = b.trim().toLowerCase();
  if (na.isEmpty || nb.isEmpty) return false;
  return na == nb || na.contains(nb) || nb.contains(na);
}
