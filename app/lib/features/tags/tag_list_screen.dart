import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../data/database/database.dart';
import '../../data/providers/tag_providers.dart';
import '../../domain/providers/tag_engine_provider.dart';
import '../../domain/tagger/tag_engine.dart';
import 'tag_utils.dart';

class TagListScreen extends ConsumerWidget {
  const TagListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(allTagsProvider);
    final usageAsync = ref.watch(tagUsageCountsProvider);
    final rules = ref.watch(tagEngineProvider).rules;

    return Scaffold(
      appBar: AppBar(title: const Text('标签')),
      body: tagsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('加载失败: $e')),
        data: (tags) {
          if (tags.isEmpty) {
            return const Center(child: Text('暂无标签\n点击 + 添加自定义标签'));
          }

          final usage = usageAsync.value ?? {};
          final systemTags = tags.where((t) => t.isSystem).toList()
            ..sort((a, b) => a.name.compareTo(b.name));
          final userTags = tags.where((t) => !t.isSystem).toList()
            ..sort((a, b) => a.name.compareTo(b.name));

          return ListView(
            padding: const EdgeInsets.only(bottom: 88),
            children: [
              if (systemTags.isNotEmpty) ...[
                _SectionHeader(title: '系统标签', count: systemTags.length),
                ...systemTags.map(
                  (tag) => _TagTile(
                    tag: tag,
                    billCount: usage[tag.id] ?? 0,
                    rule: _findRule(rules, tag.name),
                    onTap: () => _showTagDetail(context, ref, tag, rules),
                  ),
                ),
              ],
              if (userTags.isNotEmpty) ...[
                _SectionHeader(title: '我的标签', count: userTags.length),
                ...userTags.map(
                  (tag) => _TagTile(
                    tag: tag,
                    billCount: usage[tag.id] ?? 0,
                    onTap: () => _showTagDetail(context, ref, tag, rules),
                    onDelete: () => _confirmDelete(context, ref, tag),
                  ),
                ),
              ],
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/settings/tags/new'),
        child: const Icon(Icons.add),
      ),
    );
  }

  TagRule? _findRule(List<TagRule> rules, String name) {
    for (final rule in rules) {
      if (rule.tagName == name) return rule;
    }
    return null;
  }

  void _showTagDetail(
    BuildContext context,
    WidgetRef ref,
    Tag tag,
    List<TagRule> rules,
  ) {
    final rule = _findRule(rules, tag.name);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _TagAvatar(tag: tag, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tag.name, style: Theme.of(ctx).textTheme.titleLarge),
                      Text(
                        tag.isSystem ? '系统标签' : '自定义标签',
                        style: Theme.of(ctx).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (rule != null) ...[
              const SizedBox(height: 20),
              Text('自动匹配关键词', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: rule.keywords
                    .map((kw) => Chip(
                          label: Text(kw),
                          visualDensity: VisualDensity.compact,
                        ))
                    .toList(),
              ),
              if (rule.direction != null || rule.minAmount != null) ...[
                const SizedBox(height: 12),
                Text(_ruleConstraints(rule),
                    style: Theme.of(ctx).textTheme.bodySmall),
              ],
            ] else if (!tag.isSystem) ...[
              const SizedBox(height: 20),
              Text(
                '暂无自动匹配规则。导入账单时不会自动打上此标签，可在账单详情中手动关联。',
                style: Theme.of(ctx).textTheme.bodyMedium,
              ),
            ],
            if (!tag.isSystem) ...[
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/settings/tags/rule', extra: {
                    'tag': tag,
                    'existing': rule,
                  });
                },
                icon: const Icon(Icons.tune),
                label: Text(rule == null ? '添加自动规则' : '编辑自动规则'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _ruleConstraints(TagRule rule) {
    final parts = <String>[];
    if (rule.direction == BillDirection.income) {
      parts.add('仅匹配收入');
    } else if (rule.direction == BillDirection.expense) {
      parts.add('仅匹配支出');
    }
    if (rule.minAmount != null) {
      parts.add('金额 ≥ ¥${rule.minAmount!.toStringAsFixed(0)}');
    }
    return parts.join(' · ');
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Tag tag,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除标签'),
        content: Text('确定删除「${tag.name}」？已关联的账单将解除此标签。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    try {
      await ref.read(deleteTagProvider)(tag.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('已删除「${tag.name}」')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('删除失败: $e')),
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;

  const _SectionHeader({required this.title, required this.count});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        '$title ($count)',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
      ),
    );
  }
}

class _TagTile extends StatelessWidget {
  final Tag tag;
  final int billCount;
  final TagRule? rule;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _TagTile({
    required this.tag,
    required this.billCount,
    required this.onTap,
    this.rule,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final keywordPreview = rule != null && rule!.keywords.isNotEmpty
        ? rule!.keywords.take(3).join('、')
        : null;

    return ListTile(
      onTap: onTap,
      leading: _TagAvatar(tag: tag),
      title: Text(tag.name),
      subtitle: Text([
        if (billCount > 0) '$billCount 笔账单',
        if (keywordPreview != null) '关键词: $keywordPreview',
        if (keywordPreview == null && !tag.isSystem) '无自动规则',
      ].join(' · ')),
      trailing: onDelete != null
          ? IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: '删除',
              onPressed: onDelete,
            )
          : null,
    );
  }
}

class _TagAvatar extends StatelessWidget {
  final Tag tag;
  final double size;

  const _TagAvatar({required this.tag, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final color = parseTagColor(tag.color) ??
        Theme.of(context).colorScheme.primaryContainer;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: color,
      child: Text(
        tag.icon ?? tag.name.characters.first,
        style: TextStyle(fontSize: size * 0.4),
      ),
    );
  }
}
