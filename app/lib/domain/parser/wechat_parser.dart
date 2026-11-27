import 'dart:convert';
import 'dart:math';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Parses WeChat Pay CSV exports.
///
/// Typical WeChat CSV columns:
/// 交易时间, 交易类型, 交易对方, 商品, 收/支, 金额(元),
/// 支付方式, 当前状态, 交易单号, 商户单号, 备注
class WechatParser extends BillParser {
  @override
  BillSource get source => BillSource.wechat;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',').toLowerCase();
    return h.contains('微信') ||
        h.contains('wechat') ||
        (h.contains('交易时间') && h.contains('收/支'));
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
      transactionAt: findColumnIndex(headers, ['交易时间']),
      direction: findColumnIndex(headers, ['收/支']),
      counterparty: findColumnIndex(headers, ['交易对方', '对方']),
      description: findColumnIndex(headers, ['商品', '说明']),
      amount: findColumnIndex(headers, ['金额']),
      paymentMethod: findColumnIndex(headers, ['支付方式']),
      status: findColumnIndex(headers, ['当前状态', '状态']),
      referenceNo: findColumnIndex(headers, ['交易单号', '单号']),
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

    return UnifiedBill(
      id: _shortUuid(),
      source: BillSource.wechat,
      direction: direction,
      amount: amount,
      transactionAt: transactionAt,
      description: col(c.description),
      counterparty: col(c.counterparty).nullIfEmpty,
      paymentMethod: col(c.paymentMethod).nullIfEmpty,
      referenceNo: col(c.referenceNo).nullIfEmpty,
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
  final int transactionAt,
      direction,
      counterparty,
      description,
      amount,
      paymentMethod,
      status,
      referenceNo;
  const _Columns({
    required this.transactionAt,
    required this.direction,
    required this.counterparty,
    required this.description,
    required this.amount,
    required this.paymentMethod,
    required this.status,
    required this.referenceNo,
  });
}
