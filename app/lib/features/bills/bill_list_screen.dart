import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/models/unified_bill.dart';
import '../../data/providers/database_provider.dart';
import '../../data/providers/import_providers.dart';
import '../../data/providers/tag_providers.dart';
import '../../data/providers/merge_providers.dart';
import '../tags/tag_utils.dart';

class BillListScreen extends ConsumerStatefulWidget {
  const BillListScreen({super.key});

  @override
  ConsumerState<BillListScreen> createState() => _BillListScreenState();
}

class _BillListScreenState extends ConsumerState<BillListScreen> {
  bool _importing = false;
  BillSource? _filterSource;
  String _searchQuery = '';

  Future<void> _importFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'xlsx', 'xls'],
    );
    if (result == null || result.files.single.path == null) return;

    setState(() => _importing = true);
    try {
      final importFn = ref.read(importBillProvider);
      final outcome = await importFn(result.files.single.path!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('导入完成：${outcome.imported} 条，跳过 ${outcome.skipped} 条'),
        ),
      );
    } on ParseException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('导入失败：$e')),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(allBillsProvider);
    final mergeAsync = ref.watch(mergeCandidatesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('账单'),
        actions: [
          IconButton(
            icon: _importing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file),
            tooltip: '导入账单',
            onPressed: _importing ? null : _importFile,
          ),
          PopupMenuButton<BillSource?>(
            icon: Icon(
              Icons.filter_list,
              color: _filterSource != null
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
            tooltip: '按来源筛选',
            onSelected: (s) => setState(() => _filterSource = s),
            itemBuilder: (_) => [
              const PopupMenuItem(value: null, child: Text('全部来源')),
              ...BillSource.values.map(
                (s) => PopupMenuItem(value: s, child: Text(s.label)),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          mergeAsync.when(
            data: (candidates) {
              if (candidates.isEmpty) return const SizedBox.shrink();
              return MaterialBanner(
                content: Text('发现 ${candidates.length} 组疑似重复账单'),
                leading: const Icon(Icons.merge_type),
                actions: [
                  TextButton(
                    onPressed: () => context.push('/bills/merge'),
                    child: const Text('去处理'),
                  ),
                ],
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: '搜索描述或交易对方',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _searchQuery = v.trim()),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: billsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('加载失败: $e')),
              data: (bills) {
                var filtered = _filterSource == null
                    ? bills
                    : bills.where((b) => b.source == _filterSource).toList();
                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  filtered = filtered.where((b) {
                    return b.description.toLowerCase().contains(q) ||
                        (b.counterparty?.toLowerCase().contains(q) ?? false);
                  }).toList();
                }
                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      bills.isEmpty
                          ? '暂无账单记录\n点击 + 手动录入，或右上角导入文件'
                          : '当前筛选条件下暂无账单',
                    ),
                  );
                }
                return ListView.separated(
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (_, i) => _BillTile(
                    bill: filtered[i],
                    onTap: () =>
                        context.push('/bills/edit', extra: filtered[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/bills/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _BillTile extends ConsumerWidget {
  final UnifiedBill bill;
  final VoidCallback onTap;
  const _BillTile({required this.bill, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isIncome = bill.direction == BillDirection.income;
    final color = isIncome ? Colors.green : Colors.red;
    final tagsAsync = ref.watch(tagsForBillProvider(bill.id));

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: isIncome ? Colors.green.shade50 : Colors.red.shade50,
        child: Text(bill.source.label[0], style: TextStyle(color: color)),
      ),
      title:
          Text(bill.description, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${bill.counterparty ?? ''}  ${_fmt(bill.transactionAt)}',
            style: Theme.of(context).textTheme.bodySmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          tagsAsync.when(
            data: (tags) => tags.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      children: tags.take(3).map((t) {
                        final c = parseTagColor(t.color);
                        return Chip(
                          label: Text(t.name,
                              style: const TextStyle(fontSize: 11)),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          backgroundColor: c?.withValues(alpha: 0.15),
                          side: c != null
                              ? BorderSide(color: c.withValues(alpha: 0.5))
                              : null,
                          padding: EdgeInsets.zero,
                        );
                      }).toList(),
                    ),
                  ),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      isThreeLine: true,
      trailing: Text(
        '${isIncome ? "+" : "-"}¥${bill.amount.toStringAsFixed(2)}',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color:
              isIncome ? Colors.green : Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

extension on BillSource {
  String get label => switch (this) {
        BillSource.wechat => '微信',
        BillSource.alipay => '支付宝',
        BillSource.unionpay => '云闪付',
        BillSource.abc => '农行',
        BillSource.boc => '中行',
        BillSource.icbc => '工行',
        BillSource.bocom => '交行',
        BillSource.citic => '中信',
        BillSource.pingan => '平安',
        BillSource.manual => '手动',
      };
}
