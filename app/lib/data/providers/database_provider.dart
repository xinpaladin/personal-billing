import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart';

import '../database/database.dart';
import '../../core/constants.dart';
import '../models/unified_bill.dart';

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

// ─── Bills ────────────────────────────────────────────────

final allBillsProvider = StreamProvider<List<UnifiedBill>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.bills).watch().map(
        (rows) => rows.map(billFromRow).toList()
          ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)),
      );
});

UnifiedBill billFromRow(Bill row) {
  return UnifiedBill(
    id: row.id,
    importId: row.importId,
    source: row.source,
    direction: row.direction,
    amount: row.amount,
    currency: row.currency,
    transactionAt: row.transactionAt,
    bookedAt: row.bookedAt,
    description: row.description,
    counterparty: row.counterparty,
    category: row.category,
    paymentMethod: row.paymentMethod,
    referenceNo: row.referenceNo,
    status: row.status,
    rawData: row.rawData,
    sourceFile: row.sourceFile,
    notes: row.notes,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  );
}

// ─── Bills by source ──────────────────────────────────────

final billsBySourceProvider =
    StreamProvider.family<List<UnifiedBill>, BillSource>((ref, source) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)..where((b) => b.source.equalsValue(source)))
      .watch()
      .map((rows) => rows.map(billFromRow).toList()
        ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)));
});

// ─── Bills by date range ──────────────────────────────────

final billsByDateProvider =
    StreamProvider.family<List<UnifiedBill>, ({DateTime start, DateTime end})>(
        (ref, range) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)
        ..where((b) => b.transactionAt.isBetweenValues(range.start, range.end)))
      .watch()
      .map((rows) => rows.map(billFromRow).toList()
        ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt)));
});
