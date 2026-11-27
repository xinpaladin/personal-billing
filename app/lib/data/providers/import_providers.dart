import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';
import '../models/unified_bill.dart';
import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../domain/providers/parser_provider.dart';
import '../../domain/providers/tag_engine_provider.dart';
import '../../domain/tagger/tag_engine.dart';

// ─── Import Records ───────────────────────────────────────

final allImportRecordsProvider = StreamProvider<List<ImportRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.importRecords).watch().map(
        (rows) =>
            rows.toList()..sort((a, b) => b.importedAt.compareTo(a.importedAt)),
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
  final tagEngine = ref.read(tagEngineProvider);

  return (String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw ParseException('File not found', fileName: filePath);
    }

    final headersStr = file.readAsStringSync().split('\n').first;
    final headers = headersStr.split(',').map((h) => h.trim()).toList();
    final parser = registry.detect(filePath, headers);
    if (parser == null) {
      throw ParseException('No parser found', fileName: filePath);
    }

    final fileHash = sha256.convert(file.readAsBytesSync()).toString();
    final dup = await (db.select(db.importRecords)
          ..where((r) => r.fileHash.equals(fileHash)))
        .getSingleOrNull();
    if (dup != null) {
      throw ParseException('File already imported',
          fileName: filePath, details: 'Import: ${dup.id}');
    }

    final importId = _shortUuid();
    await db.into(db.importRecords).insert(ImportRecordsCompanion(
          id: drift.Value(importId),
          source: drift.Value(parser.source),
          originalName:
              drift.Value(filePath.split(Platform.pathSeparator).last),
          storedPath: drift.Value(filePath),
          fileSize: drift.Value(file.lengthSync()),
          fileHash: drift.Value(fileHash),
          rowCount: const drift.Value(0),
          importedCount: const drift.Value(0),
          skippedCount: const drift.Value(0),
          status: const drift.Value(ImportStatus.importing),
        ));

    try {
      final result = await parser.parse(filePath);
      final bills = result.bills;
      int imported = 0;
      int skipped = 0;

      final errorMessages = result.errors.map((e) => e.toString()).toList();

      for (final bill in bills) {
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
              source: drift.Value(bill.source),
              direction: drift.Value(bill.direction),
              amount: drift.Value(bill.amount),
              transactionAt: drift.Value(bill.transactionAt),
              description: drift.Value(bill.description),
              counterparty: drift.Value.absentIfNull(bill.counterparty),
              category: drift.Value.absentIfNull(bill.category),
              paymentMethod: drift.Value.absentIfNull(bill.paymentMethod),
              referenceNo: drift.Value.absentIfNull(bill.referenceNo),
              status: drift.Value(bill.status),
              rawData: drift.Value.absentIfNull(bill.rawData),
              sourceFile: drift.Value.absentIfNull(bill.sourceFile),
              notes: drift.Value.absentIfNull(bill.notes),
              createdAt: drift.Value(bill.createdAt),
              updatedAt: drift.Value(bill.updatedAt),
            ));
        await _applySuggestedTags(db, tagEngine, bill);
        imported++;
      }

      await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: const drift.Value(ImportStatus.done),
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
      await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: const drift.Value(ImportStatus.partialFail),
        errors: drift.Value(e.toString()),
      ));
      rethrow;
    }
  };
});

Future<void> _applySuggestedTags(
  AppDatabase db,
  TagEngine tagEngine,
  UnifiedBill bill,
) async {
  final suggested = tagEngine.suggestTags(bill);
  for (final tagName in suggested) {
    final tag = await (db.select(db.tags)..where((t) => t.name.equals(tagName)))
        .getSingleOrNull();
    if (tag == null) continue;
    await db.into(db.billTags).insert(
          BillTagsCompanion(
            billId: drift.Value(bill.id),
            tagId: drift.Value(tag.id),
          ),
          mode: drift.InsertMode.insertOrIgnore,
        );
  }
}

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
    await (db.delete(db.bills)..where((b) => b.importId.equals(importId))).go();
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(const ImportRecordsCompanion(
      status: drift.Value(ImportStatus.rolledBack),
    ));
  };
});

// ─── Helpers ──────────────────────────────────────────────

String _shortUuid() {
  final r = Random();
  const chars = 'abcdef0123456789';
  return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
}

// ─── Reparse ──────────────────────────────────────────────

final reparseImportProvider = Provider.autoDispose((ref) {
  final registry = ref.read(parserRegistryProvider);
  final db = ref.read(databaseProvider);
  final tagEngine = ref.read(tagEngineProvider);

  return (String importId) async {
    final record = await (db.select(db.importRecords)
          ..where((r) => r.id.equals(importId)))
        .getSingleOrNull();
    if (record == null) {
      throw ParseException('Import not found', fileName: importId, details: importId);
    }

    final filePath = record.storedPath;
    final file = File(filePath);
    if (!file.existsSync()) {
      throw ParseException('File not found', fileName: filePath);
    }

    final headersStr = file.readAsStringSync().split('\n').first;
    final headers = headersStr.split(',').map((h) => h.trim()).toList();
    final parser = registry.detect(filePath, headers);
    if (parser == null) {
      throw ParseException('No parser found', fileName: filePath);
    }

    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(const ImportRecordsCompanion(
      status: drift.Value(ImportStatus.importing),
    ));

    await (db.delete(db.bills)..where((b) => b.importId.equals(importId))).go();

    try {
      final result = await parser.parse(filePath);
      final bills = result.bills;
      int imported = 0;
      int skipped = 0;
      final errorMessages = result.errors.map((e) => e.toString()).toList();

      for (final bill in bills) {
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
              source: drift.Value(bill.source),
              direction: drift.Value(bill.direction),
              amount: drift.Value(bill.amount),
              transactionAt: drift.Value(bill.transactionAt),
              description: drift.Value(bill.description),
              counterparty: drift.Value.absentIfNull(bill.counterparty),
              category: drift.Value.absentIfNull(bill.category),
              paymentMethod: drift.Value.absentIfNull(bill.paymentMethod),
              referenceNo: drift.Value.absentIfNull(bill.referenceNo),
              status: drift.Value(bill.status),
              rawData: drift.Value.absentIfNull(bill.rawData),
              sourceFile: drift.Value.absentIfNull(bill.sourceFile),
              notes: drift.Value.absentIfNull(bill.notes),
              createdAt: drift.Value(bill.createdAt),
              updatedAt: drift.Value(bill.updatedAt),
            ));
        await _applySuggestedTags(db, tagEngine, bill);
        imported++;
      }

      await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: const drift.Value(ImportStatus.done),
        importedCount: drift.Value(imported),
        skippedCount: drift.Value(skipped),
        rowCount: drift.Value(result.bills.length + result.errors.length),
        errors: errorMessages.isNotEmpty
            ? drift.Value(errorMessages.join('; '))
            : const drift.Value.absent(),
      ));

      return ImportResult(
        importId: importId,
        imported: imported,
        skipped: skipped,
      );
    } catch (e) {
      await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
          .write(ImportRecordsCompanion(
        status: const drift.Value(ImportStatus.partialFail),
        errors: drift.Value(e.toString()),
      ));
      rethrow;
    }
  };
});
