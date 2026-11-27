import 'dart:convert';
import 'dart:math';
import 'package:drift/drift.dart';
import '../database/database.dart';

String _shortUuid() {
  final r = Random();
  const chars = 'abcdef0123456789';
  return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
}

abstract class TagRepository {
  Stream<List<Tag>> watchAll();
  Stream<List<Tag>> watchByBillId(String billId);
  Future<void> insert(String name,
      {String? icon, String? color, bool isSystem = false});
  Future<void> delete(String id);
  Future<void> assignToBill(String billId, String tagId);
  Future<void> removeFromBill(String billId, String tagId);
  Future<void> seedSystemTags();
}

class DriftTagRepository implements TagRepository {
  final AppDatabase _db;
  const DriftTagRepository(this._db);

  @override
  Stream<List<Tag>> watchAll() => _db.select(_db.tags).watch();

  @override
  Stream<List<Tag>> watchByBillId(String billId) {
    final query = _db.select(_db.billTags).join([
      innerJoin(_db.tags, _db.tags.id.equalsExp(_db.billTags.tagId)),
    ])
      ..where(_db.billTags.billId.equals(billId));
    return query
        .watch()
        .map((rows) => rows.map((r) => r.readTable(_db.tags)).toList());
  }

  @override
  Future<void> insert(String name,
      {String? icon, String? color, bool isSystem = false}) async {
    final id = _shortUuid();
    await _db.into(_db.tags).insert(TagsCompanion(
          id: Value(id),
          name: Value(name),
          icon: Value.absentIfNull(icon),
          color: Value.absentIfNull(color),
          isSystem: Value(isSystem),
        ));
    await _db.enqueueSync(
        'tags',
        id,
        'insert',
        jsonEncode({
          'name': name,
          'icon': icon,
          'color': color,
          'isSystem': isSystem,
        }));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();
    await _db.enqueueSync('tags', id, 'delete', '{}');
  }

  @override
  Future<void> assignToBill(String billId, String tagId) async {
    await _db.into(_db.billTags).insert(
          BillTagsCompanion(billId: Value(billId), tagId: Value(tagId)),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<void> removeFromBill(String billId, String tagId) async {
    await (_db.delete(_db.billTags)
          ..where((bt) => bt.billId.equals(billId) & bt.tagId.equals(tagId)))
        .go();
  }

  @override
  Future<void> seedSystemTags() async {
    final existing = await (_db.select(_db.tags)
          ..where((t) => t.isSystem.equals(true)))
        .get();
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
      await insert(name, icon: icon, color: color, isSystem: true);
    }
  }
}
