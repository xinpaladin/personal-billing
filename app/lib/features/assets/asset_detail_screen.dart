import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants.dart';
import '../../data/database/database.dart';
import '../../data/providers/asset_providers.dart';

class AssetDetailScreen extends ConsumerWidget {
  final String assetId;
  const AssetDetailScreen({super.key, required this.assetId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assetAsync = ref.watch(assetByIdProvider(assetId));
    final snapshotsAsync = ref.watch(snapshotsForAssetProvider(assetId));

    return Scaffold(
      appBar: AppBar(title: const Text('资产详情'), centerTitle: true),
      body: assetAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (asset) {
          if (asset == null) {
            return const Center(child: Text('资产不存在'));
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(asset.name,
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      Text(asset.institution ?? _typeLabel(asset.type),
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      Text(
                        '¥ ${asset.balance.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => _recordSnapshot(context, ref, asset),
                icon: const Icon(Icons.camera),
                label: const Text('记录当前余额'),
              ),
              const SizedBox(height: 16),
              Text('余额历史', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 8),
              snapshotsAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('历史加载失败: $e'),
                data: (snapshots) {
                  if (snapshots.isEmpty) {
                    return const Text('暂无历史记录，点击上方按钮记录余额');
                  }
                  return Card(
                    child: Column(
                      children: snapshots
                          .map((s) => ListTile(
                                title: Text('¥ ${s.balance.toStringAsFixed(2)}'),
                                subtitle: Text(_fmt(s.recordedAt)),
                                trailing: Text(_sourceLabel(s.source),
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ))
                          .toList(),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _recordSnapshot(
      BuildContext context, WidgetRef ref, Asset asset) async {
    final record = ref.read(recordSnapshotProvider);
    await record(asset.id, asset.balance);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已记录当前余额')),
      );
    }
  }

  String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  String _typeLabel(AssetType t) => switch (t) {
        AssetType.bankAccount => '银行账户',
        AssetType.alipayBalance => '支付宝',
        AssetType.wechatBalance => '微信钱包',
        AssetType.investment => '投资理财',
        AssetType.cash => '现金',
        AssetType.realEstate => '房产',
        AssetType.other => '其他',
      };

  String _sourceLabel(SnapshotSource s) => switch (s) {
        SnapshotSource.manual => '手动',
        SnapshotSource.synced => '同步',
      };
}
