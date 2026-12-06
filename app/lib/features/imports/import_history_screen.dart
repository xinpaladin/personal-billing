import 'package:file_picker/file_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/database/database.dart';
import '../../data/providers/import_providers.dart';
import '../../domain/pdf/pdf_import_cancelled.dart';
import 'pdf_password_dialog.dart';

/// Import history list with rollback support.
class ImportHistoryScreen extends ConsumerStatefulWidget {
  const ImportHistoryScreen({super.key});

  @override
  ConsumerState<ImportHistoryScreen> createState() =>
      _ImportHistoryScreenState();
}

class _ImportHistoryScreenState extends ConsumerState<ImportHistoryScreen> {
  bool _importing = false;

  Future<void> _importFile() async {
    final source = await showModalBottomSheet<BillSource>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final sources =
            BillSource.values.where((item) => item != BillSource.manual);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('选择账单来源')),
              for (final item in sources)
                ListTile(
                  title: Text(item.label),
                  onTap: () => Navigator.pop(context, item),
                ),
            ],
          ),
        );
      },
    );
    if (source == null || !mounted) return;

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv', 'pdf'],
    );
    if (result == null || result.files.single.path == null) return;
    if (!mounted) return;

    setState(() => _importing = true);
    try {
      final importFn = ref.read(importBillProvider);
      final outcome = await importFn(
        result.files.single.path!,
        source,
        promptPdfPassword: ({required wrongPassword}) =>
            promptPdfPassword(context, wrongPassword: wrongPassword),
      );
      if (!mounted) return;
      if (outcome.alreadyImported) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('该文件已导入，未重复写入')),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('导入完成：${outcome.imported} 条，跳过 ${outcome.skipped} 条'),
        ),
      );
    } on PdfImportCancelled {
      return;
    } on ParseException catch (e) {
      if (!mounted) return;
      const standalone = {
        '该文件正在导入',
        '这份 PDF 没有可提取的文字',
        '该来源暂不能解析 PDF',
      };
      final text = standalone.contains(e.message)
          ? e.message
          : '导入失败：${e.message}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(text)),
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
    final recordsAsync = ref.watch(allImportRecordsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('导入'),
        centerTitle: true,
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
        ],
      ),
      body: recordsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (records) {
          if (records.isEmpty) {
            return const Center(child: Text('暂无导入记录'));
          }
          return ListView.separated(
            itemCount: records.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => _ImportHistoryTile(record: records[i]),
          );
        },
      ),
    );
  }
}

class _ImportHistoryTile extends ConsumerWidget {
  final ImportRecord record;
  const _ImportHistoryTile({required this.record});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canRollback = record.status == ImportStatus.done;
    final status = _statusLabel(record.status);

    return ListTile(
      onTap: () => context.push('/imports/${record.id}'),
      leading: CircleAvatar(child: Text(record.source.label[0])),
      title: Text(record.originalName, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${record.source.label} · ${_fmt(record.importedAt)}\n'
        '导入 ${record.importedCount} 条，跳过 ${record.skippedCount} 条 · $status',
      ),
      isThreeLine: true,
      trailing: record.status == ImportStatus.rolledBack
          ? Text(
              status,
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            )
          : canRollback
              ? TextButton(
                  onPressed: () => _confirmRollback(context, ref),
                  child: const Text('撤销'),
                )
              : Text(status),
    );
  }

  Future<void> _confirmRollback(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('撤销导入'),
        content: Text(
          '将删除本次导入的 ${record.importedCount} 条账单，此操作不可恢复。\n\n'
          '文件：${record.originalName}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('撤销')),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    await ref.read(rollbackImportProvider)(record.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已撤销本次导入')),
      );
    }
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
