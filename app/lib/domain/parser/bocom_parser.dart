import 'dart:math';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses Bank of Communications (BoCom/交通银行) CSV exports.
///
/// Typical columns: 交易日期, 交易时间, 交易类型, 交易对方, 摘要,
/// 收入金额, 支出金额, 余额, 交易场所/备注
class BocomParser extends BillParser {
  @override
  BillSource get source => BillSource.bocom;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',').toLowerCase();
    return h.contains('交') && (h.contains('收入金额') || h.contains('支出金额'));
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
      counterparty: findColumnIndex(headers, ['交易对方', '对方', '户名']),
      description: findColumnIndex(headers, ['摘要', '用途', '附言', '备注']),
      incomeAmount: findColumnIndex(headers, ['收入金额', '收入']),
      expenseAmount: findColumnIndex(headers, ['支出金额', '支出']),
      category: findColumnIndex(headers, ['交易类型', '类型']),
      location: findColumnIndex(headers, ['交易场所', '场所']),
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
      source: BillSource.bocom,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description).nullIfEmpty ??
          col(c.location).nullIfEmpty ??
          col(c.category),
      counterparty: col(c.counterparty).nullIfEmpty,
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
      category,
      location;
  const _Columns({
    required this.transactionDate,
    required this.transactionTime,
    required this.counterparty,
    required this.description,
    required this.incomeAmount,
    required this.expenseAmount,
    required this.category,
    required this.location,
  });
}
