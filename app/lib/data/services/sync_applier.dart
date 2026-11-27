import 'dart:convert';

import 'package:drift/drift.dart';

import '../../core/constants.dart';
import '../database/database.dart';

/// Apply inbound sync changes to local drift tables (no re-enqueue).
class SyncApplier {
  final AppDatabase _db;
  const SyncApplier(this._db);

  Future<void> apply({
    required String tableName,
    required String recordId,
    required String action,
    required String payload,
  }) async {
    if (action == 'delete') {
      await _db.deleteBySyncChange(tableName, recordId);
      return;
    }

    final map = jsonDecode(payload) as Map<String, dynamic>;
    switch (tableName) {
      case 'bills':
        await _applyBill(recordId, map);
      case 'assets':
        await _applyAsset(recordId, map);
      case 'tags':
        await _applyTag(recordId, map);
      default:
        throw UnsupportedError('Unknown sync table: $tableName');
    }
  }

  Future<void> _applyBill(String id, Map<String, dynamic> json) async {
    await _db.into(_db.bills).insertOnConflictUpdate(
          BillsCompanion(
            id: Value(id),
            source: Value(BillSource.values.byName(json['source'] as String)),
            direction:
                Value(BillDirection.values.byName(json['direction'] as String)),
            amount: Value((json['amount'] as num).toDouble()),
            transactionAt:
                Value(DateTime.parse(json['transactionAt'] as String)),
            description: Value(json['description'] as String),
            counterparty: Value(json['counterparty'] as String?),
            category: Value(json['category'] as String?),
            status: Value(
              json['status'] != null
                  ? BillStatus.values.byName(json['status'] as String)
                  : BillStatus.completed,
            ),
            notes: Value(json['notes'] as String?),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> _applyAsset(String id, Map<String, dynamic> json) async {
    await _db.into(_db.assets).insertOnConflictUpdate(
          AssetsCompanion(
            id: Value(id),
            name: Value(json['name'] as String? ?? '未命名资产'),
            type: Value(
              json['type'] != null
                  ? AssetType.values.byName(json['type'] as String)
                  : AssetType.other,
            ),
            balance: Value((json['balance'] as num?)?.toDouble() ?? 0),
            institution: Value(json['institution'] as String?),
            isActive: Value(json['isActive'] as bool? ?? true),
            notes: Value(json['notes'] as String?),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  Future<void> _applyTag(String id, Map<String, dynamic> json) async {
    await _db.into(_db.tags).insertOnConflictUpdate(
          TagsCompanion(
            id: Value(id),
            name: Value(json['name'] as String),
            icon: Value(json['icon'] as String?),
            color: Value(json['color'] as String?),
            isSystem: Value(json['isSystem'] as bool? ?? false),
          ),
        );
  }
}
