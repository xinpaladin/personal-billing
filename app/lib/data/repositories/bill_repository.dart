import 'dart:convert';

import 'package:drift/drift.dart';

import '../database/database.dart';
import '../../core/constants.dart';
import '../models/unified_bill.dart';

abstract class BillRepository {
  Stream<List<UnifiedBill>> watchAll();
  Stream<List<UnifiedBill>> watchBySource(BillSource source);
  Stream<List<UnifiedBill>> watchByDateRange(DateTime start, DateTime end);
  Stream<UnifiedBill?> watchById(String id);
  Future<String> insert(UnifiedBill bill);
  Future<void> update(String id, UnifiedBill bill);
  Future<void> delete(String id);
  Future<void> deleteByImportId(String importId);
}

class DriftBillRepository implements BillRepository {
  final AppDatabase _db;
  const DriftBillRepository(this._db);

  @override
  Stream<List<UnifiedBill>> watchAll() =>
      _db.select(_db.bills).watch().map(_toUnified);

  @override
  Stream<List<UnifiedBill>> watchBySource(BillSource source) =>
      (_db.select(_db.bills)..where((b) => b.source.equalsValue(source)))
          .watch()
          .map(_toUnified);

  @override
  Stream<List<UnifiedBill>> watchByDateRange(DateTime start, DateTime end) =>
      (_db.select(_db.bills)
            ..where((b) => b.transactionAt.isBetweenValues(start, end)))
          .watch()
          .map(_toUnified);

  @override
  Stream<UnifiedBill?> watchById(String id) =>
      (_db.select(_db.bills)..where((b) => b.id.equals(id))).watch().map(
            (rows) => rows.isEmpty ? null : _fromRow(rows.first),
          );

  @override
  Future<String> insert(UnifiedBill bill) async {
    await _db.into(_db.bills).insert(BillsCompanion(
          id: Value(bill.id),
          importId: Value.absentIfNull(bill.importId),
          source: Value(bill.source),
          direction: Value(bill.direction),
          amount: Value(bill.amount),
          transactionAt: Value(bill.transactionAt),
          description: Value(bill.description),
          counterparty: Value.absentIfNull(bill.counterparty),
          category: Value.absentIfNull(bill.category),
          paymentMethod: Value.absentIfNull(bill.paymentMethod),
          referenceNo: Value.absentIfNull(bill.referenceNo),
          status: Value(bill.status),
          rawData: Value.absentIfNull(bill.rawData),
          sourceFile: Value.absentIfNull(bill.sourceFile),
          notes: Value.absentIfNull(bill.notes),
          createdAt: Value(bill.createdAt),
          updatedAt: Value(bill.updatedAt),
        ));
    await _db.enqueueSync(
        'bills', bill.id, 'insert', jsonEncode(_billPayload(bill)));
    return bill.id;
  }

  @override
  Future<void> update(String id, UnifiedBill bill) async {
    await (_db.update(_db.bills)..where((b) => b.id.equals(id)))
        .write(BillsCompanion(
      direction: Value(bill.direction),
      amount: Value(bill.amount),
      transactionAt: Value(bill.transactionAt),
      description: Value(bill.description),
      counterparty: Value.absentIfNull(bill.counterparty),
      category: Value.absentIfNull(bill.category),
      paymentMethod: Value.absentIfNull(bill.paymentMethod),
      referenceNo: Value.absentIfNull(bill.referenceNo),
      status: Value(bill.status),
      notes: Value.absentIfNull(bill.notes),
      updatedAt: Value(DateTime.now()),
    ));
    await _db.enqueueSync(
        'bills', id, 'update', jsonEncode(_billPayload(bill)));
  }

  @override
  Future<void> delete(String id) async {
    await (_db.delete(_db.bills)..where((b) => b.id.equals(id))).go();
    await _db.enqueueSync('bills', id, 'delete', '{}');
  }

  @override
  Future<void> deleteByImportId(String importId) async {
    await (_db.delete(_db.bills)..where((b) => b.importId.equals(importId)))
        .go();
  }

  Map<String, dynamic> _billPayload(UnifiedBill b) => {
        'source': b.source.name,
        'direction': b.direction.name,
        'amount': b.amount,
        'transactionAt': b.transactionAt.toIso8601String(),
        'description': b.description,
        'counterparty': b.counterparty,
        'category': b.category,
        'status': b.status.name,
        'notes': b.notes,
      };
}

List<UnifiedBill> _toUnified(Iterable<Bill> rows) {
  return rows.map(_fromRow).toList()
    ..sort((a, b) => b.transactionAt.compareTo(a.transactionAt));
}

UnifiedBill _fromRow(Bill row) {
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
