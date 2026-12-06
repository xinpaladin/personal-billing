import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/database/database.dart';
import 'package:personal_billing/domain/pdf/pdf_bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_import.dart';
import 'package:personal_billing/domain/pdf/pdf_import_cancelled.dart';
import 'package:personal_billing/domain/pdf/pdf_opener.dart';
import 'package:personal_billing/domain/tagger/tag_engine.dart';

import 'pdf_test_fakes.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTest(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('failed open keeps the old bill and done status', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    final importId = await db.into(db.importRecords).insertReturning(
          ImportRecordsCompanion.insert(
            source: BillSource.alipay,
            originalName: 'a.pdf',
            storedPath: path,
            fileSize: 4,
            fileHash: Value(hash),
            rowCount: 1,
            status: ImportStatus.done,
          ),
        );
    await db.into(db.bills).insert(BillsCompanion.insert(
          id: const Value('old-bill'),
          importId: Value(importId.id),
          source: BillSource.alipay,
          direction: BillDirection.expense,
          amount: 1,
          transactionAt: DateTime(2026, 1, 1),
          description: 'old',
        ));

    await expectLater(
      reparsePdf(
        db: db,
        opener: ScriptedOpener([const PdfNeedsPassword()]),
        passwords: MemoryPdfPasswordStore(),
        parsers: PdfParserRegistry([OneBillParser()]),
        tagEngine: TagEngine([]),
        prompt: ({required wrongPassword}) async => null,
        importId: importId.id,
      ),
      throwsA(isA<PdfImportCancelled>()),
    );

    final record = await (db.select(db.importRecords)
          ..where((r) => r.id.equals(importId.id)))
        .getSingle();
    expect(record.status, ImportStatus.done);
    final bills = await db.select(db.bills).get();
    expect(bills.single.id, 'old-bill');
  });

  test('successful reparse replaces the old bill and stays done', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    final importId = await db.into(db.importRecords).insertReturning(
          ImportRecordsCompanion.insert(
            source: BillSource.alipay,
            originalName: 'a.pdf',
            storedPath: path,
            fileSize: 4,
            fileHash: Value(hash),
            rowCount: 1,
            status: ImportStatus.done,
          ),
        );
    await db.into(db.bills).insert(BillsCompanion.insert(
          id: const Value('old-bill'),
          importId: Value(importId.id),
          source: BillSource.alipay,
          direction: BillDirection.expense,
          amount: 1,
          transactionAt: DateTime(2026, 1, 1),
          description: 'old',
        ));

    await reparsePdf(
      db: db,
      opener: ScriptedOpener([const PdfOpened('meal', encrypted: false)]),
      passwords: MemoryPdfPasswordStore(),
      parsers: PdfParserRegistry([OneBillParser(billId: 'new-bill')]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async => null,
      importId: importId.id,
    );

    final record = await (db.select(db.importRecords)
          ..where((r) => r.id.equals(importId.id)))
        .getSingle();
    expect(record.status, ImportStatus.done);
    expect(record.id, importId.id);
    final bills = await db.select(db.bills).get();
    expect(bills.map((bill) => bill.id), ['new-bill']);
    expect(bills.single.importId, importId.id);
  });

  test('successful reparse clears stale errors from partialFail', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    final importId = await db.into(db.importRecords).insertReturning(
          ImportRecordsCompanion.insert(
            source: BillSource.alipay,
            originalName: 'a.pdf',
            storedPath: path,
            fileSize: 4,
            fileHash: Value(hash),
            rowCount: 1,
            status: ImportStatus.partialFail,
            errors: const Value('previous failure'),
          ),
        );
    await db.into(db.bills).insert(BillsCompanion.insert(
          id: const Value('old-bill'),
          importId: Value(importId.id),
          source: BillSource.alipay,
          direction: BillDirection.expense,
          amount: 1,
          transactionAt: DateTime(2026, 1, 1),
          description: 'old',
        ));

    await reparsePdf(
      db: db,
      opener: ScriptedOpener([const PdfOpened('meal', encrypted: false)]),
      passwords: MemoryPdfPasswordStore(),
      parsers: PdfParserRegistry([OneBillParser(billId: 'new-bill')]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async => null,
      importId: importId.id,
    );

    final record = await (db.select(db.importRecords)
          ..where((r) => r.id.equals(importId.id)))
        .getSingle();
    expect(record.status, ImportStatus.done);
    expect(record.errors, null);
    final bills = await db.select(db.bills).get();
    expect(bills.map((bill) => bill.id), ['new-bill']);
  });
}
