import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:riverpod/riverpod.dart';
import 'package:drift/drift.dart' as drift;

import 'database_provider.dart';
import '../database/database.dart';
import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../domain/pdf/pdf_import.dart';
import '../../domain/pdf/pdf_providers.dart';
import '../../domain/providers/parser_provider.dart';
import '../../domain/providers/tag_engine_provider.dart';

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

  return (
    String filePath,
    BillSource source, {
    PdfPasswordPrompt? promptPdfPassword,
  }) async {
    if (filePath.toLowerCase().endsWith('.pdf')) {
      if (promptPdfPassword == null) {
        throw ParseException('PDF password prompt is required',
            fileName: filePath);
      }
      return importPdf(
        db: db,
        opener: ref.read(pdfOpenerProvider),
        passwords: ref.read(pdfPasswordStoreProvider),
        parsers: ref.read(pdfParserRegistryProvider),
        tagEngine: tagEngine,
        prompt: promptPdfPassword,
        filePath: filePath,
        source: source,
      );
    }

    final file = File(filePath);
    if (!file.existsSync()) {
      throw ParseException('File not found', fileName: filePath);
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
          source: drift.Value(source),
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
      final result = await registry.parse(filePath, source);
      final written = await writeParsedBills(
        db: db,
        tagEngine: tagEngine,
        importId: importId,
        result: result,
      );
      final imported = written.imported;
      final skipped = written.skipped;

      final errorMessages = result.errors.map((e) => e.toString()).toList();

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
  final opener = ref.read(pdfOpenerProvider);
  final passwords = ref.read(pdfPasswordStoreProvider);
  final parsers = ref.read(pdfParserRegistryProvider);

  return (String importId, {PdfPasswordPrompt? promptPdfPassword}) async {
    final record = await (db.select(db.importRecords)
          ..where((r) => r.id.equals(importId)))
        .getSingleOrNull();
    if (record == null) {
      throw ParseException('Import not found',
          fileName: importId, details: importId);
    }
    if (record.storedPath.toLowerCase().endsWith('.pdf')) {
      if (promptPdfPassword == null) {
        throw ParseException(
          'PDF password prompt is required',
          fileName: record.storedPath,
        );
      }
      return reparsePdf(
        db: db,
        opener: opener,
        passwords: passwords,
        parsers: parsers,
        tagEngine: tagEngine,
        prompt: promptPdfPassword,
        importId: importId,
      );
    }

    final filePath = record.storedPath;
    final file = File(filePath);
    if (!file.existsSync()) {
      throw ParseException('File not found', fileName: filePath);
    }

    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(const ImportRecordsCompanion(
      status: drift.Value(ImportStatus.importing),
    ));

    await (db.delete(db.bills)..where((b) => b.importId.equals(importId))).go();

    try {
      final result = await registry.parse(filePath, record.source);
      final written = await writeParsedBills(
        db: db,
        tagEngine: tagEngine,
        importId: importId,
        result: result,
      );
      final imported = written.imported;
      final skipped = written.skipped;
      final errorMessages = result.errors.map((e) => e.toString()).toList();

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
