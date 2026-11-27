import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/database/database.dart';
import '../../domain/providers/tag_engine_provider.dart';
import '../../domain/tagger/tag_engine.dart';

class TagRuleFormScreen extends ConsumerStatefulWidget {
  final Tag tag;
  final TagRule? existing;

  const TagRuleFormScreen({super.key, required this.tag, this.existing});

  @override
  ConsumerState<TagRuleFormScreen> createState() => _TagRuleFormScreenState();
}

class _TagRuleFormScreenState extends ConsumerState<TagRuleFormScreen> {
  late final TextEditingController _keywords;
  BillDirection? _direction;
  final _minAmount = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _keywords = TextEditingController(
      text: widget.existing?.keywords.join('、') ?? '',
    );
    _direction = widget.existing?.direction;
    if (widget.existing?.minAmount != null) {
      _minAmount.text = widget.existing!.minAmount!.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _keywords.dispose();
    _minAmount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final kws = _keywords.text
        .split(RegExp(r'[,，、\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (kws.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请至少填写一个关键词')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final rule = TagRule(
        tagName: widget.tag.name,
        keywords: kws,
        direction: _direction,
        minAmount: double.tryParse(_minAmount.text.trim()),
      );
      await ref.read(tagRuleStoreProvider).saveRule(rule);
      ref.invalidate(customTagRulesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('规则已保存')),
        );
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    setState(() => _saving = true);
    try {
      await ref.read(tagRuleStoreProvider).deleteRule(widget.tag.name);
      ref.invalidate(customTagRulesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已删除自定义规则')),
        );
        context.pop();
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('编辑规则 · ${widget.tag.name}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _keywords,
            decoration: const InputDecoration(
              labelText: '关键词',
              hintText: '用逗号或顿号分隔，如：咖啡、星巴克',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<BillDirection?>(
            value: _direction,
            decoration: const InputDecoration(
              labelText: '收支方向（可选）',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: null, child: Text('不限')),
              DropdownMenuItem(value: BillDirection.income, child: Text('仅收入')),
              DropdownMenuItem(value: BillDirection.expense, child: Text('仅支出')),
            ],
            onChanged: (v) => setState(() => _direction = v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _minAmount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: '最低金额（可选）',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('保存'),
          ),
          if (widget.existing != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: _saving ? null : _delete,
              child: const Text('删除自定义规则'),
            ),
          ],
        ],
      ),
    );
  }
}
