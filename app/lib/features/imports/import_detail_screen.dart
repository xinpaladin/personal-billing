import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/database/database.dart';
import '../../domain/pdf/pdf_import_cancelled.dart';
import 'pdf_password_dialog.dart';
import '../../data/models/unified_bill.dart';
import '../../data/providers/bill_providers.dart';
import '../../data/providers/import_providers.dart';

class ImportDetailScreen extends ConsumerWidget {
  final String importId;
  const ImportDetailScreen({super.key, required this.importId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordAsync = ref.watch(importRecordByIdProvider(importId));
    final billsAsync = ref.watch(billsByImportProvider(importId));

    return Scaffold(
      appBar: AppBar(title: const Text('导入详情'), centerTitle: true),
      body: recordAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (record) {
          if (record == null) {
            return const Center(child: Text('导入记录不存在'));
          }
          return Column(
            children: [
              _ImportHeader(record: record),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    if (record.status == ImportStatus.done)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => _rollback(context, ref, record),
                          child: const Text('撤销导入'),
                        ),
                      ),
                    if (record.status == ImportStatus.done)
                      const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: record.status == ImportStatus.importing
                            ? null
                            : () => _reparse(context, ref, record),
                        child: const Text('重新解析'),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: billsAsync.when(
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Center(child: Text('账单加载失败: $e')),
                  data: (bills) {
                    if (bills.isEmpty) {
                      return const Center(child: Text('暂无账单'));
                    }
                    return ListView.separated(
                      itemCount: bills.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) => _BillRow(bill: bills[i]),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _rollback(
    BuildContext context,
    WidgetRef ref,
    ImportRecord record,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('撤销导入'),
        content: Text(
          '将删除本次导入的 ${record.importedCount} 条账单，此操作不可恢复。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('撤销'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await ref.read(rollbackImportProvider)(record.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已撤销本次导入')),
      );
      context.pop();
    }
  }

  Future<void> _reparse(
    BuildContext context,
    WidgetRef ref,
    ImportRecord record,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重新解析'),
        content: const Text('将删除本批账单并按原文件重新导入，是否继续？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('继续'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      final result = await ref.read(reparseImportProvider)(
        record.id,
        promptPdfPassword: ({required wrongPassword}) =>
            promptPdfPassword(context, wrongPassword: wrongPassword),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '重新解析完成：导入 ${result.imported} 条，跳过 ${result.skipped} 条',
            ),
          ),
        );
      }
    } on PdfImportCancelled {
      return;
    } on ParseException catch (e) {
      if (!context.mounted) return;
      const standalone = {
        '这份 PDF 没有可提取的文字',
        '该来源暂不能解析 PDF',
      };
      final text = standalone.contains(e.message)
          ? e.message
          : '重新解析失败: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('重新解析失败: $e')),
        );
      }
    }
  }
}

class _ImportHeader extends StatelessWidget {
  final ImportRecord record;
  const _ImportHeader({required this.record});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              record.originalName,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('来源：${record.source.label}'),
            Text('状态：${_statusLabel(record.status)}'),
            Text(
              '导入 ${record.importedCount} 条，跳过 ${record.skippedCount} 条',
            ),
            if (record.errors != null && record.errors!.isNotEmpty)
              Text(
                '错误：${record.errors}',
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  final UnifiedBill bill;
  const _BillRow({required this.bill});

  @override
  Widget build(BuildContext context) {
    final isIncome = bill.direction == BillDirection.income;
    final color = isIncome ? Colors.green : Colors.red;
    return ListTile(
      title: Text(bill.description, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(_fmt(bill.transactionAt)),
      trailing: Text(
        '${isIncome ? '+' : '-'}¥${bill.amount.toStringAsFixed(2)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String _statusLabel(ImportStatus status) => switch (status) {
      ImportStatus.importing => '导入中',
      ImportStatus.done => '已完成',
      ImportStatus.partialFail => '部分失败',
      ImportStatus.rolledBack => '已撤销',
    };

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
