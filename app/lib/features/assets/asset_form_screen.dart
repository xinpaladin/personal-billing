import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/repositories/asset_repository.dart';

final _assetRepoProvider = Provider<AssetRepository>((ref) {
  throw UnimplementedError('Override before use');
});

class AssetFormScreen extends ConsumerStatefulWidget {
  const AssetFormScreen({super.key});

  @override
  ConsumerState<AssetFormScreen> createState() => _AssetFormScreenState();
}

class _AssetFormScreenState extends ConsumerState<AssetFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _balanceCtrl = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  AssetType _type = AssetType.bankAccount;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _balanceCtrl.dispose();
    _institutionCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('添加资产'),
        actions: [
          TextButton(onPressed: _submit, child: const Text('保存')),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          DropdownButtonFormField<AssetType>(
            value: _type,
            decoration: const InputDecoration(
                labelText: '类型', border: OutlineInputBorder()),
            items: AssetType.values
                .map((t) =>
                    DropdownMenuItem(value: t, child: Text(_label(t))))
                .toList(),
            onChanged: (v) => setState(() => _type = v!),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameCtrl,
            decoration: const InputDecoration(
                labelText: '名称',
                hintText: '例如：工行储蓄卡',
                border: OutlineInputBorder()),
            validator: (v) =>
                v == null || v.trim().isEmpty ? '请输入名称' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _balanceCtrl,
            decoration: const InputDecoration(
                labelText: '余额 (¥)',
                prefixText: '¥ ',
                border: OutlineInputBorder()),
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _institutionCtrl,
            decoration: const InputDecoration(
                labelText: '机构',
                hintText: '例如：招商银行',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _notesCtrl,
            decoration: const InputDecoration(
                labelText: '备注', border: OutlineInputBorder()),
            maxLines: 2,
          ),
        ]),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final balance = double.tryParse(_balanceCtrl.text.trim()) ?? 0;
    ref.read(_assetRepoProvider).insert(
          name: _nameCtrl.text.trim(),
          type: _type,
          balance: balance,
          institution: _institutionCtrl.text.trim().nullIfEmpty,
          notes: _notesCtrl.text.trim().nullIfEmpty,
        );
    if (context.mounted) context.pop();
  }

  String _label(AssetType t) => switch (t) {
        AssetType.bankAccount => '银行账户',
        AssetType.alipayBalance => '支付宝',
        AssetType.wechatBalance => '微信钱包',
        AssetType.investment => '投资理财',
        AssetType.cash => '现金',
        AssetType.realEstate => '房产',
        AssetType.other => '其他',
      };
}

extension on String {
  String? get nullIfEmpty => isEmpty ? null : this;
}
