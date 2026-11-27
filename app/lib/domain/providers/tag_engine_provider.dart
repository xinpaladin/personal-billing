import 'package:riverpod/riverpod.dart';

import '../../data/services/tag_rule_store.dart';
import '../tagger/tag_engine.dart';

final customTagRulesProvider = FutureProvider<List<TagRule>>((ref) async {
  return TagRuleStore().loadCustomRules();
});

final tagEngineProvider = Provider<TagEngine>((ref) {
  final custom = ref.watch(customTagRulesProvider).value ?? [];
  return TagEngine.createWithCustom(custom);
});

final tagRuleStoreProvider = Provider((ref) => TagRuleStore());
