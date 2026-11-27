import 'dart:math';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses Ping An Bank (平安银行) CSV exports.
///
/// Typical columns: 交易日期, 交易时间, 摘要, 交易对方, 收入, 支出, 余额, 币种, 备注
class PinganParser extends BillParser {
  @override
  BillSource get source => BillSource.pingan;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',').toLowerCase();
    return h.contains('平安') && (h.contains('收入') || h.contains('支出'));
  }

  @override
  Future<ParseResult> parse(String filePath) async {
    final rows = readCsv(filePath);
    if (rows.isEmpty) throw ParseException('Empty CSV', fileName: filePath);

    final headers = rows.first.map((h) => h.toString().trim()).toList();
    final dataRows = rows.skip(1).where((r) => r.isNotEmpty).toList();
    if (dataRows.isEmpty)
      throw ParseException('No data rows', fileName: filePath);

    final cols = _mapColumns(headers);
    final bills = <UnifiedBill>[];
    final errors = <ParseError>[];
    final fileName = filePath.split('/').last;
    var rowIndex = 0;

    for (final row in dataRows) {
      rowIndex++;
      try {
        bills.add(_rowToBill(row, cols, fileName, rowIndex));
      } on Object catch (e) {
        errors.add(ParseError(
            rowIndex: rowIndex, message: e.toString(), rawRow: row.join(',')));
      }
    }
    return ParseResult(bills: bills, errors: errors);
  }

  _Columns _mapColumns(List<String> headers) {
    return _Columns(
      transactionDate: findColumnIndex(headers, ['交易日期', '日期']),
      transactionTime: findColumnIndex(headers, ['交易时间', '时间']),
      counterparty: findColumnIndex(headers, ['交易对方', '对方']),
      description: findColumnIndex(headers, ['摘要', '用途', '备注']),
      incomeAmount: findColumnIndex(headers, ['收入']),
      expenseAmount: findColumnIndex(headers, ['支出']),
    );
  }

  UnifiedBill _rowToBill(
      List<dynamic> row, _Columns c, String fileName, int rowIndex) {
    final now = DateTime.now();
    String col(int i) =>
        i >= 0 && i < row.length ? row[i].toString().trim() : '';

    final dtStr = '${col(c.transactionDate)} ${col(c.transactionTime)}'.trim();
    final transactionAt = DateTime.tryParse(dtStr);
    if (transactionAt == null) throw FormatException('Invalid date: $dtStr');

    final income = _parseAmount(col(c.incomeAmount));
    final expense = _parseAmount(col(c.expenseAmount));
    final direction = income > 0 ? BillDirection.income : BillDirection.expense;
    final amount = income > 0 ? income : expense;

    return UnifiedBill(
      id: _shortUuid(),
      source: BillSource.pingan,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description),
      counterparty: col(c.counterparty).nullIfEmpty,
      status: BillStatus.completed,
      sourceFile: fileName,
      createdAt: now,
      updatedAt: now,
    );
  }

  double _parseAmount(String s) {
    final cleaned = s.replaceAll(RegExp(r'[¥,，]'), '').trim();
    return double.tryParse(cleaned) ?? 0;
  }

  String _shortUuid() {
    final r = Random();
    const chars = 'abcdef0123456789';
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }
}

class _Columns {
  final int transactionDate,
      transactionTime,
      counterparty,
      description,
      incomeAmount,
      expenseAmount;
  const _Columns({
    required this.transactionDate,
    required this.transactionTime,
    required this.counterparty,
    required this.description,
    required this.incomeAmount,
    required this.expenseAmount,
  });
}
