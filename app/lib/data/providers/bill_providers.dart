import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';
import '../../core/constants.dart';

// ─── CRUD ─────────────────────────────────────────────────

final createBillProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (BillsCompanion companion) => db.into(db.bills).insert(companion);
});

final updateBillProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String id, BillsCompanion companion) =>
      (db.update(db.bills)..where((b) => b.id.equals(id))).write(companion);
});

final deleteBillProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String id) =>
      (db.delete(db.bills)..where((b) => b.id.equals(id))).go();
});

final deleteBillsByImportProvider = Provider((ref) {
  final db = ref.read(databaseProvider);
  return (String importId) =>
      (db.delete(db.bills)..where((b) => b.importId.equals(importId))).go();
});

// ─── Bill by ID ───────────────────────────────────────────

final billByIdProvider =
    StreamProvider.family<UnifiedBill?, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)..where((b) => b.id.equals(id))).watch().map(
        (rows) => rows.isEmpty ? null : _billFromRow(rows.first),
      );
});

// ─── Bills by import ──────────────────────────────────────

final billsByImportProvider =
    StreamProvider.family<List<UnifiedBill>, String>((ref, importId) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.bills)..where((b) => b.importId.equals(importId)))
      .watch()
      .map((rows) => rows.map(_billFromRow).toList());
});

// ─── Monthly summary ──────────────────────────────────────

final monthlySummaryProvider =
    StreamProvider<Map<int, MonthlySummary>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.bills).watch().map((rows) {
    final summary = <int, MonthlySummary>{};
    for (final row in rows) {
      final month = row.transactionAt.month;
      final entry = summary.putIfAbsent(month, () => MonthlySummary());
      entry.count++;
      if (_parseEnum(BillDirection.values, row.direction) ==
          BillDirection.income) {
        entry.income += row.amount;
      } else {
        entry.expense += row.amount;
      }
    }
    return summary;
  });
});

class MonthlySummary {
  double income = 0;
  double expense = 0;
  int count = 0;
  double get balance => income - expense;
}
