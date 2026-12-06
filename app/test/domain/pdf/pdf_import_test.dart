import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/core/exceptions.dart';
import 'package:personal_billing/data/database/database.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_import.dart';
import 'package:personal_billing/domain/pdf/pdf_import_cancelled.dart';
import 'package:personal_billing/domain/pdf/pdf_opener.dart';
import 'package:personal_billing/domain/pdf/pdf_password_store.dart';
import 'package:personal_billing/domain/tagger/tag_engine.dart';

class MemoryPdfPasswordStore implements PdfPasswordStore {
  final values = <String, String>{};
  @override
  Future<String?> read(String fileHash) async => values[fileHash];
  @override
  Future<void> save(String fileHash, String password) async {
    values[fileHash] = password;
  }
}

class ScriptedOpener implements PdfOpener {
  ScriptedOpener(this.script);
  final List<PdfOpenResult> script;
  final passwords = <String?>[];
  var index = 0;

  @override
  Future<PdfOpenResult> open(String filePath, {String? password}) async {
    passwords.add(password);
    return script[index++];
  }
}

class OneBillParser implements PdfBillParser {
  @override
  BillSource get source => BillSource.alipay;

  @override
  ParseResult parse(String text, String fileName) {
    final at = DateTime(2026, 1, 2);
    return ParseResult(bills: [
      UnifiedBill(
        id: 'bill-1',
        source: source,
        direction: BillDirection.expense,
        amount: 12.5,
        transactionAt: at,
        description: text,
        createdAt: at,
        updatedAt: at,
      ),
    ]);
  }
}

Future<String> writeTempPdf() async {
  final file = File(
    '${Directory.systemTemp.path}/personal-billing-${DateTime.now().microsecondsSinceEpoch}.pdf',
  );
  await file.writeAsBytes([1, 2, 3, 4]);
  return file.path;
}

void main() {
  late AppDatabase db;
  late MemoryPdfPasswordStore passwords;

  setUp(() {
    db = AppDatabase.forTest(NativeDatabase.memory());
    passwords = MemoryPdfPasswordStore();
  });

  tearDown(() async {
    await db.close();
  });

  test('first encrypted import saves the password and writes one bill', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    final opener = ScriptedOpener([
      const PdfNeedsPassword(),
      const PdfOpened('meal', encrypted: true),
    ]);
    String? prompted;
    final result = await importPdf(
      db: db,
      opener: opener,
      passwords: passwords,
      parsers: PdfParserRegistry([OneBillParser()]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async {
        prompted = wrongPassword ? 'wrong' : 'first';
        return 'secret';
      },
      filePath: path,
      source: BillSource.alipay,
    );

    expect(prompted, 'first');
    expect(passwords.values[hash], 'secret');
    expect(result.alreadyImported, isFalse);
    expect(result.imported, 1);
    expect(await db.select(db.bills).get(), hasLength(1));
  });

  test('done file opens and does not write', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    await db.into(db.importRecords).insert(ImportRecordsCompanion.insert(
          source: BillSource.alipay,
          originalName: 'a.pdf',
          storedPath: path,
          fileSize: 4,
          fileHash: Value(hash),
          rowCount: 0,
          status: ImportStatus.done,
        ));
    final opener = ScriptedOpener([
      const PdfOpened('meal', encrypted: false),
    ]);
    final result = await importPdf(
      db: db,
      opener: opener,
      passwords: passwords,
      parsers: PdfParserRegistry([OneBillParser()]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async => 'unused',
      filePath: path,
      source: BillSource.alipay,
    );

    expect(result.alreadyImported, isTrue);
    expect(result.importId, isNull);
    expect(opener.passwords, [null]);
    expect(await db.select(db.bills).get(), isEmpty);
    expect(await db.select(db.importRecords).get(), hasLength(1));
  });

  test('cancel does not create an import record', () async {
    final path = await writeTempPdf();
    final opener = ScriptedOpener([const PdfNeedsPassword()]);
    await expectLater(
      importPdf(
        db: db,
        opener: opener,
        passwords: passwords,
        parsers: PdfParserRegistry([OneBillParser()]),
        tagEngine: TagEngine([]),
        prompt: ({required wrongPassword}) async => null,
        filePath: path,
        source: BillSource.alipay,
      ),
      throwsA(isA<PdfImportCancelled>()),
    );
    expect(await db.select(db.importRecords).get(), isEmpty);
  });

  test('importing hash is rejected before open', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    await db.into(db.importRecords).insert(ImportRecordsCompanion.insert(
          source: BillSource.alipay,
          originalName: 'a.pdf',
          storedPath: path,
          fileSize: 4,
          fileHash: Value(hash),
          rowCount: 0,
          status: ImportStatus.importing,
        ));
    final opener = ScriptedOpener(const []);
    await expectLater(
      importPdf(
        db: db,
        opener: opener,
        passwords: passwords,
        parsers: PdfParserRegistry(const []),
        tagEngine: TagEngine([]),
        prompt: ({required wrongPassword}) async => null,
        filePath: path,
        source: BillSource.alipay,
      ),
      throwsA(
        isA<ParseException>().having((e) => e.message, 'message', '该文件正在导入'),
      ),
    );
    expect(opener.index, 0);
  });

  test('rolled back hash can be imported again', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    await db.into(db.importRecords).insert(ImportRecordsCompanion.insert(
          source: BillSource.alipay,
          originalName: 'a.pdf',
          storedPath: path,
          fileSize: 4,
          fileHash: Value(hash),
          rowCount: 0,
          status: ImportStatus.rolledBack,
        ));
    final result = await importPdf(
      db: db,
      opener: ScriptedOpener([const PdfOpened('meal', encrypted: false)]),
      passwords: passwords,
      parsers: PdfParserRegistry([OneBillParser()]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async => null,
      filePath: path,
      source: BillSource.alipay,
    );
    expect(result.imported, 1);
    expect(await db.select(db.importRecords).get(), hasLength(2));
  });

  test('partialFail hash can be imported again', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    await db.into(db.importRecords).insert(ImportRecordsCompanion.insert(
          source: BillSource.alipay,
          originalName: 'a.pdf',
          storedPath: path,
          fileSize: 4,
          fileHash: Value(hash),
          rowCount: 0,
          status: ImportStatus.partialFail,
        ));
    final result = await importPdf(
      db: db,
      opener: ScriptedOpener([const PdfOpened('meal', encrypted: false)]),
      passwords: passwords,
      parsers: PdfParserRegistry([OneBillParser()]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async => null,
      filePath: path,
      source: BillSource.alipay,
    );
    expect(result.imported, 1);
    expect(await db.select(db.importRecords).get(), hasLength(2));
  });

  test('no text does not create an import record', () async {
    final path = await writeTempPdf();
    await expectLater(
      importPdf(
        db: db,
        opener: ScriptedOpener([const PdfNoText(encrypted: false)]),
        passwords: passwords,
        parsers: PdfParserRegistry([OneBillParser()]),
        tagEngine: TagEngine([]),
        prompt: ({required wrongPassword}) async => null,
        filePath: path,
        source: BillSource.alipay,
      ),
      throwsA(
        isA<ParseException>().having(
          (e) => e.message,
          'message',
          '这份 PDF 没有可提取的文字',
        ),
      ),
    );
    expect(await db.select(db.importRecords).get(), isEmpty);
  });

  test('wrong saved password prompts again and overwrites it', () async {
    final path = await writeTempPdf();
    final hash = sha256.convert(File(path).readAsBytesSync()).toString();
    passwords.values[hash] = 'old';
    final opener = ScriptedOpener([
      const PdfNeedsPassword(),
      const PdfWrongPassword(),
      const PdfOpened('meal', encrypted: true),
    ]);
    final flags = <bool>[];
    await importPdf(
      db: db,
      opener: opener,
      passwords: passwords,
      parsers: PdfParserRegistry([OneBillParser()]),
      tagEngine: TagEngine([]),
      prompt: ({required wrongPassword}) async {
        flags.add(wrongPassword);
        return wrongPassword ? 'new' : 'old';
      },
      filePath: path,
      source: BillSource.alipay,
    );
    expect(opener.passwords, [null, 'old', 'new']);
    expect(flags, [false, true]);
    expect(passwords.values[hash], 'new');
  });
}
