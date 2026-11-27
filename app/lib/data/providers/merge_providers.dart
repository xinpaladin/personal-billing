import 'package:riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/merge/merge_detector.dart';
import 'bill_providers.dart';
import 'database_provider.dart' show allBillsProvider;

String mergePairKey(String idA, String idB) {
  return idA.compareTo(idB) <= 0 ? '$idA:$idB' : '$idB:$idA';
}

final dismissedMergePairsProvider =
    FutureProvider<Set<String>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getStringList('dismissed_merge_pairs')?.toSet() ?? {};
});

final mergeCandidatesProvider = Provider<AsyncValue<List<MergeCandidate>>>((ref) {
  final billsAsync = ref.watch(allBillsProvider);
  final dismissedAsync = ref.watch(dismissedMergePairsProvider);

  return billsAsync.when(
    loading: () => const AsyncValue.loading(),
    error: (e, st) => AsyncValue.error(e, st),
    data: (bills) {
      return dismissedAsync.when(
        loading: () => const AsyncValue.loading(),
        error: (e, st) => AsyncValue.error(e, st),
        data: (dismissed) {
          final candidates = findMergeCandidates(bills)
              .where((c) => !dismissed.contains(mergePairKey(c.a.id, c.b.id)))
              .toList();
          return AsyncValue.data(candidates);
        },
      );
    },
  );
});

final resolveMergeProvider = Provider((ref) {
  final deleteBill = ref.read(deleteBillProvider);
  return (String keepId, String removeId) async {
    await deleteBill(removeId);
    final prefs = await SharedPreferences.getInstance();
    final key = mergePairKey(keepId, removeId);
    final dismissed = prefs.getStringList('dismissed_merge_pairs') ?? [];
    if (!dismissed.contains(key)) {
      dismissed.add(key);
      await prefs.setStringList('dismissed_merge_pairs', dismissed);
    }
  };
});

final dismissMergePairProvider = Provider((ref) {
  return (String idA, String idB) async {
    final prefs = await SharedPreferences.getInstance();
    final key = mergePairKey(idA, idB);
    final dismissed = prefs.getStringList('dismissed_merge_pairs') ?? [];
    if (!dismissed.contains(key)) {
      dismissed.add(key);
      await prefs.setStringList('dismissed_merge_pairs', dismissed);
    }
    ref.invalidate(dismissedMergePairsProvider);
  };
});
