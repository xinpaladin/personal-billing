import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';
import '../../data/repositories/bill_repository.dart';

final _billRepoProvider = Provider<BillRepository>((ref) {
  throw UnimplementedError('Override before use');
});

final _billsProvider = StreamProvider<List<UnifiedBill>>((ref) {
  final repo = ref.watch(_billRepoProvider);
  return repo.watchAll();
});

class BillListScreen extends ConsumerWidget {
  const BillListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billsAsync = ref.watch(_billsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('账单'),
        actions: [
          PopupMenuButton<BillSource>(
            icon: const Icon(Icons.filter_list),
            onSelected: (_) {},
            itemBuilder: (_) => BillSource.values
                .map((s) => PopupMenuItem(value: s, child: Text(s.label)))
                .toList(),
          ),
        ],
      ),
      body: billsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (bills) {
          if (bills.isEmpty) {
            return const Center(child: Text('暂无账单记录\n点击右下角 + 手动录入'));
          }
          return ListView.separated(
            itemCount: bills.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => _BillTile(
              bill: bills[i],
              onTap: () => context.push('/bills/edit', extra: bills[i]),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/bills/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _BillTile extends StatelessWidget {
  final UnifiedBill bill;
  final VoidCallback onTap;
  const _BillTile({required this.bill, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isIncome = bill.direction == BillDirection.income;
    final color = isIncome ? Colors.green : Colors.red;
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: isIncome ? Colors.green.shade50 : Colors.red.shade50,
        child: Text(bill.source.label[0], style: TextStyle(color: color)),
      ),
      title: Text(bill.description, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${bill.counterparty ?? ''}  ${_fmt(bill.transactionAt)}',
        style: Theme.of(context).textTheme.bodySmall,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: Text(
        '${isIncome ? "+" : "-"}¥${bill.amount.toStringAsFixed(2)}',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isIncome ? Colors.green : Theme.of(context).colorScheme.onSurface),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

extension on BillSource {
  String get label => switch (this) {
    BillSource.wechat => '微信', BillSource.alipay => '支付宝',
    BillSource.cloudpay => '云支付', BillSource.abc => '农行',
    BillSource.boc => '中行', BillSource.icbc => '工行',
    BillSource.bocom => '交行', BillSource.citic => '中信',
    BillSource.pingan => '平安', BillSource.manual => '手动',
  };
}
