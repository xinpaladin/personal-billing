import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' show Value;

import '../database/database.dart';
import '../../core/constants.dart';
import '../models/unified_bill.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  throw UnimplementedError('Override databaseProvider before use');
});

// ─── Bills ────────────────────────────────────────────────

final allBillsProvider = StreamProvider<List<UnifiedBill>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.bills).watch().map(
    (rows) => rows.map(_billFromRow).toList()
      ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)),
  );
});

UnifiedBill _billFromRow(Bill row) {
  return UnifiedBill(
    id: row.id,
    importId: row.importId,
    source: _parseEnum(BillSource.values, row.source),
    direction: _parseEnum(BillDirection.values, row.direction),
    amount: row.amount,
    currency: row.currency,
    transactionAt: row.transactionAt,
    bookedAt: row.bookedAt,
    description: row.description,
    counterparty: row.counterparty,
    category: row.category,
    paymentMethod: row.paymentMethod,
    referenceNo: row.referenceNo,
    status: _parseEnum(BillStatus.values, row.status),
    rawData: row.rawData,
    sourceFile: row.sourceFile,
    notes: row.notes,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

T _parseEnum<T extends Enum>(List<T> values, String name) {
  return values.firstWhere((e) => e.name == name, orElse: () => values.first);
}

// ─── Bills by source ──────────────────────────────────────

final billsBySourceProvider =
    StreamProvider.family<List<UnifiedBill>, BillSource>((ref, source) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)..where((b) => b.source.equals(source.name)))
      .watch()
      .map((rows) => rows.map(_billFromRow).toList()
        ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)));
});

// ─── Bills by date range ──────────────────────────────────

final billsByDateProvider = StreamProvider.family<
    List<UnifiedBill>, ({DateTime start, DateTime end})>((ref, range) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)
        ..where((b) => b.transactionAt.isBetweenValues(range.start, range.end)))
      .watch()
      .map((rows) => rows.map(_billFromRow).toList()
        ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)));
});
