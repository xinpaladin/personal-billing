import 'dart:math';

import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../core/constants.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses UnionPay QuickPass (云闪付) CSV exports.
///
/// Typical columns: 交易时间, 交易类型, 交易对方, 金额, 收支方向, 摘要, 交易状态
class UnionpayParser extends BillParser {
  @override
  BillSource get source => BillSource.unionpay;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',').toLowerCase();
    return h.contains('云闪付') || (h.contains('银联') && h.contains('收支方向'));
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
      transactionTime: findColumnIndex(headers, ['交易时间', '时间']),
      counterparty: findColumnIndex(headers, ['交易对方', '商户', '对方']),
      description: findColumnIndex(headers, ['摘要', '描述', '说明', '附言']),
      amount: findColumnIndex(headers, ['金额', '交易金额']),
      direction: findColumnIndex(headers, ['收支方向', '收支', '方向']),
      category: findColumnIndex(headers, ['交易类型', '类型']),
    );
  }

  UnifiedBill _rowToBill(
      List<dynamic> row, _Columns c, String fileName, int rowIndex) {
    final now = DateTime.now();
    String col(int i) =>
        i >= 0 && i < row.length ? row[i].toString().trim() : '';

    final transactionAt = DateTime.tryParse(col(c.transactionTime));
    if (transactionAt == null)
      throw FormatException('Invalid date: ${col(c.transactionTime)}');

    final directionStr = col(c.direction);
    final isIncome = directionStr.contains('收入') || directionStr.contains('入账');
    final direction = isIncome ? BillDirection.income : BillDirection.expense;
    final amount = _parseAmount(col(c.amount));

    return UnifiedBill(
      id: _shortUuid(),
      source: BillSource.unionpay,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description),
      counterparty: col(c.counterparty).nullIfEmpty,
      category: col(c.category).nullIfEmpty,
      status: BillStatus.completed,
      sourceFile: fileName,
      createdAt: now,
      updatedAt: now,
    );
  }

  double _parseAmount(String s) {
    final cleaned =
        s.replaceAll(RegExp(r'[¥,，]'), '').replaceAll('-', '').trim();
    return double.tryParse(cleaned) ?? 0;
  }

  String _shortUuid() {
    final r = Random();
    const chars = 'abcdef0123456789';
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }
}

class _Columns {
  final int transactionTime,
      counterparty,
      description,
      amount,
      direction,
      category;
  const _Columns({
    required this.transactionTime,
    required this.counterparty,
    required this.description,
    required this.amount,
    required this.direction,
    required this.category,
  });
}
