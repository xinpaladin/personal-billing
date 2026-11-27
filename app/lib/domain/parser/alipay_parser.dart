import 'dart:convert';
import 'dart:math';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses Alipay CSV exports.
///
/// Typical Alipay CSV columns:
/// 交易号, 商家订单号, 交易创建时间, 付款时间, 最近修改时间,
/// 交易来源地, 类型, 交易对方, 商品名称, 金额, 收/支,
/// 交易状态, 服务费, 成功退款, 备注, 资金状态
class AlipayParser extends BillParser {
  @override
  BillSource get source => BillSource.alipay;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',').toLowerCase();
    return h.contains('支付宝') ||
        h.contains('alipay') ||
        (h.contains('交易号') && h.contains('交易对方'));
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
          rowIndex: rowIndex,
          message: e.toString(),
          rawRow: row.join(','),
        ));
      }
    }
    return ParseResult(bills: bills, errors: errors);
  }

  _Columns _mapColumns(List<String> headers) {
    return _Columns(
      referenceNo: findColumnIndex(headers, ['交易号']),
      transactionAt: findColumnIndex(headers, ['交易创建时间', '付款时间']),
      direction: findColumnIndex(headers, ['收/支']),
      counterparty: findColumnIndex(headers, ['交易对方', '对方']),
      description: findColumnIndex(headers, ['商品名称', '商品', '说明']),
      amount: findColumnIndex(headers, ['金额']),
      status: findColumnIndex(headers, ['交易状态', '状态']),
      category: findColumnIndex(headers, ['类型', '交易分类']),
      notes: findColumnIndex(headers, ['备注']),
    );
  }

  UnifiedBill _rowToBill(
      List<dynamic> row, _Columns c, String fileName, int rowIndex) {
    final now = DateTime.now();
    String col(int i) =>
        i >= 0 && i < row.length ? row[i].toString().trim() : '';

    final rawAmount = col(c.amount).replaceAll(RegExp(r'[¥,，]'), '').trim();
    final amount = double.tryParse(rawAmount) ?? 0.0;

    final directionStr = col(c.direction);
    final direction = directionStr.contains('收入') || directionStr.contains('入账')
        ? BillDirection.income
        : directionStr.contains('转账')
            ? BillDirection.transfer
            : BillDirection.expense;

    final dateStr = col(c.transactionAt);
    final transactionAt = DateTime.tryParse(dateStr);
    if (transactionAt == null) {
      throw FormatException('Invalid date: $dateStr');
    }

    final statusStr = col(c.status);
    final status = statusStr.contains('失败') || statusStr.contains('关闭')
        ? BillStatus.failed
        : BillStatus.completed;

    return UnifiedBill(
      id: _shortUuid(),
      source: BillSource.alipay,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description),
      counterparty: col(c.counterparty).nullIfEmpty,
      category: col(c.category).nullIfEmpty,
      referenceNo: col(c.referenceNo).nullIfEmpty,
      status: status,
      notes: col(c.notes).nullIfEmpty,
      rawData: jsonEncode(row.map((c) => c.toString()).toList()),
      sourceFile: fileName,
      createdAt: now,
      updatedAt: now,
    );
  }

  String _shortUuid() {
    final r = Random();
    const chars = 'abcdef0123456789';
    return List.generate(16, (_) => chars[r.nextInt(chars.length)]).join();
  }
}

class _Columns {
  final int referenceNo,
      transactionAt,
      direction,
      counterparty,
      description,
      amount,
      status,
      category,
      notes;
  const _Columns({
    required this.referenceNo,
    required this.transactionAt,
    required this.direction,
    required this.counterparty,
    required this.description,
    required this.amount,
    required this.status,
    required this.category,
    required this.notes,
  });
}
