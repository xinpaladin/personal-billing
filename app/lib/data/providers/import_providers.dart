import 'dart:io';
import 'dart:math';

import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';
import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../domain/parser/bill_parser.dart';

// ─── Import Records ───────────────────────────────────────

final allImportRecordsProvider = StreamProvider<List<ImportRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.importRecords).watch().map(
        (rows) => rows.toList()
          ..sort((a, b) => b.importedAt.compareTo(a.importedAt)),
      );
});

final importRecordByIdProvider =
    StreamProvider.family<ImportRecord?, String>((ref, id) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.importRecords)..where((r) => r.id.equals(id)))
      .watch()
      .map((rows) => rows.isEmpty ? null : rows.first);
});

// ─── Import orchestration ─────────────────────────────────

final importBillProvider = Provider.autoDispose((ref) {
  final registry = ref.read(parserRegistryProvider);
  final db = ref.read(databaseProvider);

  return (String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw ParseException('File not found', fileName: filePath);
    }

    // Detect parser
    final headersStr = file.readAsStringSync().split('\n').first;
    final headers = headersStr.split(',').map((h) => h.trim()).toList();
    final parser = registry.detect(filePath, headers);
    if (parser == null) {
      throw ParseException('No parser found', fileName: filePath);
    }

    // Hash guard
    final fileHash = file.lengthSync().toString();
    final dup = await (db.select(db.importRecords)
          ..where((r) => r.fileHash.equals(fileHash)))
        .getSingleOrNull();
    if (dup != null) {
      throw ParseException('File already imported',
          fileName: filePath, details: 'Import: ${dup.id}');
    }

    // Create import record
    final importId = _shortUuid();
    await db.into(db.importRecords).insert(ImportRecordsCompanion(
      id: drift.Value(importId),
      source: drift.Value(parser.source.name),
      originalName: drift.Value(filePath.split('/').last),
      storedPath: drift.Value(filePath),
      fileSize: drift.Value(file.lengthSync()),
      fileHash: drift.Value(fileHash),
      rowCount: const drift.Value(0),
      importedCount: const drift.Value(0),
      skippedCount: const drift.Value(0),
      status: drift.Value(ImportStatus.importing.name),
    ));

    try {
      final result = await parser.parse(filePath);
      final bills = result.bills;
      int imported = 0;
      int skipped = 0;

      // Collect parse errors for the import record
      final errorMessages = result.errors.map((e) => e.toString()).toList();

      for (final bill in bills) {
        // Dedup by referenceNo
        if (bill.referenceNo != null && bill.referenceNo!.isNotEmpty) {
          final existing = await (db.select(db.bills)
                ..where((b) => b.referenceNo.equals(bill.referenceNo!)))
              .getSingleOrNull();
          if (existing != null) {
            skipped++;
            continue;
          }
        }

        await db.into(db.bills).insert(BillsCompanion(
          id: drift.Value(bill.id),
          importId: drift.Value(importId),
          source: drift.Value(bill.source.name),
          direction: drift.Value(bill.direction.name),
          amount: drift.Value(bill.amount),
          transactionAt: drift.Value(bill.transactionAt),
          description: drift.Value(bill.description),
          counterparty: drift.Value.absentIfNull(bill.counterparty),
          category: drift.Value.absentIfNull(bill.category),
          paymentMethod: drift.Value.absentIfNull(bill.paymentMethod),
          referenceNo: drift.Value.absentIfNull(bill.referenceNo),
          status: drift.Value(bill.status.name),
          rawData: drift.Value.absentIfNull(bill.rawData),
          sourceFile: drift.Value.absentIfNull(bill.sourceFile),
          notes: drift.Value.absentIfNull(bill.notes),
          createdAt: drift.Value(bill.createdAt),
          updatedAt: drift.Value(bill.updatedAt),
        ));
        imported++;
      }

      await (db.update(db.importRecords)
            ..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: drift.Value(ImportStatus.done.name),
        importedCount: drift.Value(imported),
        skippedCount: drift.Value(skipped),
        rowCount: drift.Value(result.bills.length + result.errors.length),
        errors: errorMessages.isNotEmpty
            ? drift.Value(errorMessages.join('; '))
            : const drift.Value.absent(),
      ));

      return ImportResult(
          importId: importId, imported: imported, skipped: skipped);
    } catch (e) {
      await (db.update(db.importRecords)
            ..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: drift.Value(ImportStatus.partialFail.name),
        errors: drift.Value(e.toString()),
      ));
      rethrow;
    }
  };
});

class ImportResult {
  final String importId;
  final int imported;
  final int skipped;
  const ImportResult(
      {required this.importId, required this.imported, required this.skipped});
}

// ─── Rollback ─────────────────────────────────────────────

final rollbackImportProvider = Provider.autoDispose((ref) {
  final db = ref.read(databaseProvider);
  return (String importId) async {
    await (db.delete(db.bills)
          ..where((b) => b.importId.equals(importId)))
        .go();
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(ImportRecordsCompanion(
      status: drift.Value(ImportStatus.rolledBack.name),
    ));
  };
});

// ─── Helpers ──────────────────────────────────────────────

String _shortUuid() {
  final r = Random();
  const chars = 'abcdef0123456789';
  return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
}
