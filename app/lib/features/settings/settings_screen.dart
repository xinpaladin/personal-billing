import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/providers/backup_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置'), centerTitle: true),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.history),
            title: const Text('导入历史'),
            subtitle: const Text('查看导入记录，撤销误导入'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/imports'),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync),
            title: const Text('云同步'),
            subtitle: const Text('登录与同步设置'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push('/settings/sync'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.save_alt),
            title: const Text('导出备份'),
            subtitle: const Text('将所有数据导出为 JSON 文件'),
            onTap: () => _exportBackup(context, ref),
          ),
          ListTile(
            leading: const Icon(Icons.restore),
            title: const Text('恢复备份'),
            subtitle: const Text('从 JSON 文件恢复（将覆盖现有数据）'),
            onTap: () => _restoreBackup(context, ref),
          ),
        ],
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context, WidgetRef ref) async {
    try {
      final json = await ref.read(exportBackupProvider)();
      final path = await FilePicker.saveFile(
        dialogTitle: '保存备份',
        fileName:
            'personal-billing-backup-${DateTime.now().millisecondsSinceEpoch}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
        bytes: utf8.encode(json),
      );
      if (path == null) return;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已导出至 $path')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('导出失败: $e')),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result == null || result.files.single.path == null) return;

    try {
      final json = await File(result.files.single.path!).readAsString();
      final preview = ref.read(previewBackupProvider)(json);
      if (!context.mounted) return;

      final exported = preview.exportedAt != null
          ? '${preview.exportedAt!.year}-${preview.exportedAt!.month.toString().padLeft(2, '0')}-${preview.exportedAt!.day.toString().padLeft(2, '0')}'
          : '未知';

      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('确认恢复备份'),
          content: Text(
            '备份导出时间：$exported\n'
            '账单 ${preview.bills} 条，标签 ${preview.tags} 个，'
            '资产 ${preview.assets} 项，导入记录 ${preview.imports} 条。\n\n'
            '恢复将覆盖当前所有本地数据，是否继续？',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('恢复'),
            ),
          ],
        ),
      );
      if (ok != true || !context.mounted) return;

      final stats = await ref.read(restoreBackupProvider)(json);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '恢复完成：${stats.bills} 条账单，${stats.tags} 个标签，'
              '${stats.assets} 项资产',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('恢复失败: $e')),
        );
      }
    }
  }
}
