import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/unified_bill.dart';
import '../../data/providers/merge_providers.dart';
import '../../domain/merge/merge_detector.dart';

class MergeReviewScreen extends ConsumerWidget {
  const MergeReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final candidatesAsync = ref.watch(mergeCandidatesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('疑似重复账单'), centerTitle: true),
      body: candidatesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (candidates) {
          if (candidates.isEmpty) {
            return const Center(child: Text('暂无待处理的重复账单'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: candidates.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _MergeCard(candidate: candidates[i]),
          );
        },
      ),
    );
  }
}

class _MergeCard extends ConsumerWidget {
  final MergeCandidate candidate;
  const _MergeCard({required this.candidate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final badge = candidate.confidence == MergeConfidence.auto
        ? '高置信'
        : '建议合并';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Chip(
                  label: Text(badge),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: candidate.confidence == MergeConfidence.auto
                      ? Colors.orange.shade100
                      : Colors.blue.shade50,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    candidate.reason,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _BillSummary(label: '账单 A', bill: candidate.a),
            const Divider(height: 24),
            _BillSummary(label: '账单 B', bill: candidate.b),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _resolve(ref, keep: candidate.a.id, remove: candidate.b.id, context: context),
                    child: const Text('保留 A'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _resolve(ref, keep: candidate.b.id, remove: candidate.a.id, context: context),
                    child: const Text('保留 B'),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => _dismiss(ref, context),
                  child: const Text('忽略'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resolve(
    WidgetRef ref, {
    required String keep,
    required String remove,
    required BuildContext context,
  }) async {
    await ref.read(resolveMergeProvider)(keep, remove);
    ref.invalidate(dismissedMergePairsProvider);
    ref.invalidate(mergeCandidatesProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已合并，保留一条记录')),
      );
    }
  }

  Future<void> _dismiss(WidgetRef ref, BuildContext context) async {
    await ref.read(dismissMergePairProvider)(candidate.a.id, candidate.b.id);
    ref.invalidate(mergeCandidatesProvider);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已忽略此配对')),
      );
    }
  }
}

class _BillSummary extends StatelessWidget {
  final String label;
  final UnifiedBill bill;
  const _BillSummary({required this.label, required this.bill});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(bill.description, style: Theme.of(context).textTheme.titleSmall),
        Text(
          '${bill.counterparty ?? ''} · ¥${bill.amount.toStringAsFixed(2)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
