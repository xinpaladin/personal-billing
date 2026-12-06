import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/database/database.dart';
import '../parser/bill_parser.dart';
import '../tagger/tag_engine.dart';
import 'pdf_bill_parser.dart';
import 'pdf_import_cancelled.dart';
import 'pdf_opener.dart';
import 'pdf_password_store.dart';

typedef PdfPasswordPrompt = Future<String?> Function(
    {required bool wrongPassword});

class ImportResult {
  final String? importId;
  final int imported;
  final int skipped;
  final bool alreadyImported;

  const ImportResult({
    this.importId,
    this.imported = 0,
    this.skipped = 0,
    this.alreadyImported = false,
  });
}

Future<({int imported, int skipped})> writeParsedBills({
  required AppDatabase db,
  required TagEngine tagEngine,
  required String importId,
  required ParseResult result,
}) async {
  var imported = 0;
  var skipped = 0;
  for (final bill in result.bills) {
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
          id: Value(bill.id),
          importId: Value(importId),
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
    final suggested = tagEngine.suggestTags(bill);
    for (final tagName in suggested) {
      final tag = await (db.select(db.tags)
            ..where((t) => t.name.equals(tagName)))
          .getSingleOrNull();
      if (tag == null) continue;
      await db.into(db.billTags).insert(
            BillTagsCompanion(
              billId: Value(bill.id),
              tagId: Value(tag.id),
            ),
            mode: InsertMode.insertOrIgnore,
          );
    }
    imported++;
  }
  return (imported: imported, skipped: skipped);
}

Future<ImportResult> importPdf({
  required AppDatabase db,
  required PdfOpener opener,
  required PdfPasswordStore passwords,
  required PdfParserRegistry parsers,
  required TagEngine tagEngine,
  required PdfPasswordPrompt prompt,
  required String filePath,
  required BillSource source,
}) async {
  final hash = sha256.convert(File(filePath).readAsBytesSync()).toString();
  final existing = await (db.select(db.importRecords)
        ..where((r) => r.fileHash.equals(hash)))
      .get();
  if (existing.any((row) => row.status == ImportStatus.importing)) {
    throw ParseException('该文件正在导入', fileName: filePath);
  }

  final parsed = await _openAndParsePdf(
    opener: opener,
    passwords: passwords,
    parsers: parsers,
    prompt: prompt,
    filePath: filePath,
    hash: hash,
    source: source,
    returnBeforeParse: () =>
        existing.any((row) => row.status == ImportStatus.done),
  );
  if (parsed == null) {
    return const ImportResult(alreadyImported: true);
  }

  final fileName = filePath.split(Platform.pathSeparator).last;
  final importId = _importId();
  final file = File(filePath);
  await db.into(db.importRecords).insert(ImportRecordsCompanion(
        id: Value(importId),
        source: Value(source),
        originalName: Value(fileName),
        storedPath: Value(filePath),
        fileSize: Value(file.lengthSync()),
        fileHash: Value(hash),
        rowCount: const Value(0),
        importedCount: const Value(0),
        skippedCount: const Value(0),
        status: const Value(ImportStatus.importing),
      ));

  try {
    final written = await writeParsedBills(
      db: db,
      tagEngine: tagEngine,
      importId: importId,
      result: parsed,
    );
    final errorMessages = parsed.errors.map((e) => e.toString()).toList();
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(ImportRecordsCompanion(
      status: const Value(ImportStatus.done),
      importedCount: Value(written.imported),
      skippedCount: Value(written.skipped),
      rowCount: Value(parsed.bills.length + parsed.errors.length),
      errors: errorMessages.isNotEmpty
          ? Value(errorMessages.join('; '))
          : const Value.absent(),
    ));
    return ImportResult(
      importId: importId,
      imported: written.imported,
      skipped: written.skipped,
    );
  } catch (e) {
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(ImportRecordsCompanion(
      status: const Value(ImportStatus.partialFail),
      errors: Value(e.toString()),
    ));
    rethrow;
  }
}

Future<ImportResult> reparsePdf({
  required AppDatabase db,
  required PdfOpener opener,
  required PdfPasswordStore passwords,
  required PdfParserRegistry parsers,
  required TagEngine tagEngine,
  required PdfPasswordPrompt prompt,
  required String importId,
}) async {
  final record = await (db.select(db.importRecords)
        ..where((r) => r.id.equals(importId)))
      .getSingleOrNull();
  if (record == null) {
    throw ParseException('Import not found',
        fileName: importId, details: importId);
  }

  final filePath = record.storedPath;
  final file = File(filePath);
  if (!file.existsSync()) {
    throw ParseException('File not found', fileName: filePath);
  }
  final hash =
      record.fileHash ?? sha256.convert(file.readAsBytesSync()).toString();

  final opened = await _requireOpenedPdf(
    opener: opener,
    passwords: passwords,
    prompt: prompt,
    filePath: filePath,
    hash: hash,
  );
  final fileName = filePath.split(Platform.pathSeparator).last;
  final ParseResult parsed =
      parsers.parse(opened, record.source, fileName);

  try {
    await (db.delete(db.bills)..where((b) => b.importId.equals(importId))).go();
    final written = await writeParsedBills(
      db: db,
      tagEngine: tagEngine,
      importId: importId,
      result: parsed,
    );
    final errorMessages = parsed.errors.map((e) => e.toString()).toList();
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(ImportRecordsCompanion(
      status: const Value(ImportStatus.done),
      importedCount: Value(written.imported),
      skippedCount: Value(written.skipped),
      rowCount: Value(parsed.bills.length + parsed.errors.length),
      errors: errorMessages.isNotEmpty
          ? Value(errorMessages.join('; '))
          : const Value(null),
    ));
    return ImportResult(
      importId: importId,
      imported: written.imported,
      skipped: written.skipped,
    );
  } catch (e) {
    await (db.update(db.importRecords)..where((r) => r.id.equals(importId)))
        .write(ImportRecordsCompanion(
      status: const Value(ImportStatus.partialFail),
      errors: Value(e.toString()),
    ));
    rethrow;
  }
}

Future<PdfOpened> _requireOpenedPdf({
  required PdfOpener opener,
  required PdfPasswordStore passwords,
  required PdfPasswordPrompt prompt,
  required String filePath,
  required String hash,
}) async {
  final opened = await _openPdf(
    opener: opener,
    passwords: passwords,
    prompt: prompt,
    filePath: filePath,
    hash: hash,
  );
  if (opened is PdfNoText) {
    throw ParseException('这份 PDF 没有可提取的文字', fileName: filePath);
  }
  if (opened is! PdfOpened) {
    throw ParseException('无法打开 PDF', fileName: filePath);
  }
  return opened;
}

Future<ParseResult?> _openAndParsePdf({
  required PdfOpener opener,
  required PdfPasswordStore passwords,
  required PdfParserRegistry parsers,
  required PdfPasswordPrompt prompt,
  required String filePath,
  required String hash,
  required BillSource source,
  bool Function()? returnBeforeParse,
}) async {
  final opened = await _requireOpenedPdf(
    opener: opener,
    passwords: passwords,
    prompt: prompt,
    filePath: filePath,
    hash: hash,
  );
  if (returnBeforeParse?.call() ?? false) return null;
  final fileName = filePath.split(Platform.pathSeparator).last;
  return parsers.parse(opened, source, fileName);
}

Future<PdfOpenResult> _openPdf({
  required PdfOpener opener,
  required PdfPasswordStore passwords,
  required PdfPasswordPrompt prompt,
  required String filePath,
  required String hash,
}) async {
  String? passwordUsed;
  var result = await opener.open(filePath);

  if (result is PdfNeedsPassword) {
    final stored = await passwords.read(hash);
    if (stored != null) {
      passwordUsed = stored;
      result = await opener.open(filePath, password: stored);
    }
  }

  while (result is PdfNeedsPassword || result is PdfWrongPassword) {
    final entered = await prompt(wrongPassword: result is PdfWrongPassword);
    if (entered == null) throw const PdfImportCancelled();
    passwordUsed = entered;
    result = await opener.open(filePath, password: entered);
  }

  final encrypted = switch (result) {
    PdfOpened(:final encrypted) => encrypted,
    PdfNoText(:final encrypted) => encrypted,
    _ => false,
  };
  if (encrypted && passwordUsed != null) {
    await passwords.save(hash, passwordUsed);
  }
  return result;
}

String _importId() {
  final random = Random();
  const chars = 'abcdef0123456789';
  return List.generate(16, (_) => chars[random.nextInt(chars.length)]).join();
}
