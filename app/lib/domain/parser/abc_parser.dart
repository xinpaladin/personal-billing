import 'dart:math';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses Agricultural Bank of China (ABC) CSV exports.
///
/// Typical columns: 交易日期, 交易时间, 交易类型, 对方账号,
/// 对方户名, 摘要, 收入金额, 支出金额, 余额, 交易行名
class AbcParser extends BillParser {
  @override
  BillSource get source => BillSource.abc;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',');
    final hasAmountCols = h.contains('收入金额') && h.contains('支出金额');

    // Bank name in header row (some exports include it)
    if (h.contains('农') || h.contains('农行') || h.contains('农业银行')) {
      return hasAmountCols;
    }

    // Typical ABC export: 交易日期 + 收入金额/支出金额 (+ 对方户名 or 交易行名)
    return hasAmountCols &&
        h.contains('交易日期') &&
        (h.contains('对方户名') || h.contains('交易行名') || h.contains('对方账号'));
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
      counterparty: findColumnIndex(headers, ['对方户名', '户名', '交易对方']),
      description: findColumnIndex(headers, ['摘要', '用途', '附言']),
      incomeAmount: findColumnIndex(headers, ['收入金额', '收入']),
      expenseAmount: findColumnIndex(headers, ['支出金额', '支出']),
      referenceNo: findColumnIndex(headers, ['流水号', '凭证号']),
      category: findColumnIndex(headers, ['交易类型', '类型']),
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
      source: BillSource.abc,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description),
      counterparty: col(c.counterparty).nullIfEmpty,
      referenceNo: col(c.referenceNo).nullIfEmpty,
      category: col(c.category).nullIfEmpty,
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
      expenseAmount,
      referenceNo,
      category;
  const _Columns({
    required this.transactionDate,
    required this.transactionTime,
    required this.counterparty,
    required this.description,
    required this.incomeAmount,
    required this.expenseAmount,
    required this.referenceNo,
    required this.category,
  });
}
