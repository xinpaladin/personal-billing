import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';

// ─── All tags ─────────────────────────────────────────────

final allTagsProvider = StreamProvider<List<Tag>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.tags).watch().map(
        (rows) =>
            rows.toList()..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
      );
});

// ─── System vs user tags ─────────────────────────────────

final userTagsProvider = StreamProvider<List<Tag>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.tags)..where((t) => t.isSystem.equals(false)))
      .watch()
      .map((rows) => rows.toList());
});

// ─── Tag CRUD ─────────────────────────────────────────────

final createTagProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String name, {String? icon, String? color}) {
    return db.into(db.tags).insert(TagsCompanion(
          name: drift.Value(name),
          icon: drift.Value.absentIfNull(icon),
          color: drift.Value.absentIfNull(color),
        ));
  };
});

final deleteTagProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String id) =>
      (db.delete(db.tags)..where((t) => t.id.equals(id))).go();
});

// ─── Bill-Tag association ─────────────────────────────────

final addTagToBillProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String billId, String tagId) {
    return db.into(db.billTags).insert(
          BillTagsCompanion(
              billId: drift.Value(billId), tagId: drift.Value(tagId)),
          mode: drift.InsertMode.insertOrIgnore,
        );
  };
});

final removeTagFromBillProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String billId, String tagId) {
    return (db.delete(db.billTags)
          ..where((bt) => bt.billId.equals(billId) & bt.tagId.equals(tagId)))
        .go();
  };
});

final tagsForBillProvider =
    StreamProvider.family<List<Tag>, String>((ref, billId) {
  final db = ref.watch(databaseProvider);
  final query = db.select(db.billTags).join([
    drift.innerJoin(db.tags, db.tags.id.equalsExp(db.billTags.tagId)),
  ])
    ..where(db.billTags.billId.equals(billId));
  return query
      .watch()
      .map((rows) => rows.map((r) => r.readTable(db.tags)).toList());
});

// ─── Usage counts ─────────────────────────────────────────

final tagUsageCountsProvider = StreamProvider<Map<String, int>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.billTags).watch().map((rows) {
    final counts = <String, int>{};
    for (final row in rows) {
      counts[row.tagId] = (counts[row.tagId] ?? 0) + 1;
    }
    return counts;
  });
});

// ─── Seed system tags ─────────────────────────────────────

final seedSystemTagsProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return () async {
    final existing =
        await (db.select(db.tags)..where((t) => t.isSystem.equals(true))).get();
    if (existing.isNotEmpty) return;

    const preset = [
      ('工资', '💰', '#22c55e'),
      ('奖金', '🎁', '#22c55e'),
      ('投资收益', '📈', '#22c55e'),
      ('退款', '↩️', '#22c55e'),
      ('其他收入', '💵', '#22c55e'),
      ('餐饮', '🍜', '#ef4444'),
      ('交通', '🚗', '#ef4444'),
      ('购物', '🛒', '#ef4444'),
      ('住房', '🏠', '#ef4444'),
      ('水电', '💡', '#ef4444'),
      ('通讯', '📱', '#ef4444'),
      ('医疗', '🏥', '#ef4444'),
      ('教育', '📚', '#ef4444'),
      ('娱乐', '🎮', '#ef4444'),
      ('人情', '🎀', '#ef4444'),
      ('日用', '🧹', '#ef4444'),
      ('其他', '📌', '#ef4444'),
    ];

    for (final (name, icon, color) in preset) {
      await db.into(db.tags).insert(TagsCompanion(
            name: drift.Value(name),
            icon: drift.Value(icon),
            color: drift.Value(color),
            isSystem: const drift.Value(true),
          ));
    }
  };
});
