import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/database/database.dart';
import '../../data/repositories/asset_repository.dart';

final _assetRepoProvider = Provider<AssetRepository>((ref) {
  throw UnimplementedError('Override before use');
});

final _assetsProvider = StreamProvider<List<Asset>>((ref) {
  return ref.watch(_assetRepoProvider).watchAll();
});

class AssetListScreen extends ConsumerWidget {
  const AssetListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final assetsAsync = ref.watch(_assetsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('资产')),
      body: assetsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (list) {
          if (list.isEmpty) {
            return const Center(child: Text('暂无资产\n点击 + 添加'));
          }
          final netWorth = list.fold(0.0, (s, a) => s + a.balance);
          return Column(children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(children: [
                const Text('净资产', style: TextStyle(fontSize: 14)),
                Text('¥ ${netWorth.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              ]),
            ),
            Expanded(
              child: ListView.separated(
                itemCount: list.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (_, i) => ListTile(
                  leading: CircleAvatar(child: Text(_icon(list[i].type))),
                  title: Text(list[i].name),
                  subtitle: Text(list[i].institution ?? _label(list[i].type)),
                  trailing: Text('¥ ${list[i].balance.toStringAsFixed(2)}'),
                ),
              ),
            ),
          ]);
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/assets/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

String _icon(String t) => switch (t) {
      'bank_account' => '银', 'alipay_balance' => '支',
      'wechat_balance' => '微', 'investment' => '投',
      'cash' => '现', 'real_estate' => '房', _ => '资',
    };

String _label(String t) => switch (t) {
      'bank_account' => '银行账户', 'alipay_balance' => '支付宝',
      'wechat_balance' => '微信钱包', 'investment' => '投资理财',
      'cash' => '现金', 'real_estate' => '房产', _ => '其他',
    };
