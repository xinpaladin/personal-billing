import 'dart:io';

import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/data/models/unified_bill.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_bill_parser.dart';
import 'package:personal_billing/domain/pdf/pdf_opener.dart';
import 'package:personal_billing/domain/pdf/pdf_password_store.dart';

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
  OneBillParser({this.billId = 'bill-1'});

  final String billId;

  @override
  BillSource get source => BillSource.alipay;

  @override
  ParseResult parse(String text, String fileName) {
    final at = DateTime(2026, 1, 2);
    return ParseResult(bills: [
      UnifiedBill(
        id: billId,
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
