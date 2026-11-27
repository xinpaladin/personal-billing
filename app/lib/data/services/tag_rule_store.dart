import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/tagger/tag_engine.dart';

const _storageKey = 'custom_tag_rules_v1';

class TagRuleStore {
  Future<List<TagRule>> loadCustomRules() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => TagRule.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRule(TagRule rule) async {
    final rules = await loadCustomRules();
    final updated = [
      ...rules.where((r) => r.tagName != rule.tagName),
      rule,
    ];
    await _persist(updated);
  }

  Future<void> deleteRule(String tagName) async {
    final rules = await loadCustomRules();
    await _persist(rules.where((r) => r.tagName != tagName).toList());
  }

  Future<void> _persist(List<TagRule> rules) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(rules.map((r) => r.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
