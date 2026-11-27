import 'dart:math';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../core/extensions.dart';
import '../../data/models/unified_bill.dart';
import 'bill_parser.dart';

/// Industrial and Commercial Bank of China (ICBC) CSV exports.
/// Typical: 交易日期, 摘要, 交易场所, 收入, 支出, 币种, 余额
class IcbcParser extends BillParser {
  @override
  BillSource get source => BillSource.icbc;

  @override
  bool canParse(String filePath, List<String> headers) {
    final h = headers.join(',');
    return h.contains('工行') ||
        h.contains('工商') ||
        (h.contains('摘要') && h.contains('交易场所'));
  }

  @override
  Future<ParseResult> parse(String filePath) async {
    final rows = readCsv(filePath);
    if (rows.isEmpty) throw ParseException('Empty CSV', fileName: filePath);

    final headers = rows.first.map((h) => h.toString().trim()).toList();
    final dataRows = rows.skip(1).where((r) => r.isNotEmpty).toList();
    if (dataRows.isEmpty)
      throw ParseException('No data rows', fileName: filePath);

    final cols = _map(headers);
    final bills = <UnifiedBill>[];
    final errors = <ParseError>[];
    final fn = filePath.split('/').last;

    for (var i = 0; i < dataRows.length; i++) {
      try {
        bills.add(_row(dataRows[i], cols, fn));
      } on Object catch (e) {
        errors.add(ParseError(
            rowIndex: i + 1,
            message: e.toString(),
            rawRow: dataRows[i].join(',')));
      }
    }
    return ParseResult(bills: bills, errors: errors);
  }

  _Cols _map(List<String> h) {
    int f(String n) => h.indexWhere((x) => x.contains(n));
    return _Cols(
        date: f('交易日期'),
        desc: f('摘要'),
        location: f('交易场所'),
        income: f('收入'),
        expense: f('支出'));
  }

  UnifiedBill _row(List<dynamic> r, _Cols c, String fn) {
    final now = DateTime.now();
    String v(int i) => i >= 0 && i < r.length ? r[i].toString().trim() : '';

    final dt = DateTime.tryParse(v(c.date));
    if (dt == null) throw FormatException('Invalid date: ${v(c.date)}');

    double a(String s) =>
        double.tryParse(s.replaceAll(RegExp(r'[¥,，]'), '').trim()) ?? 0;
    final inc = a(v(c.income));
    final exp = a(v(c.expense));

    return UnifiedBill(
      id: _uid(),
      source: BillSource.icbc,
      direction: inc > 0 ? BillDirection.income : BillDirection.expense,
      amount: inc > 0 ? inc : exp,
      transactionAt: dt,
      description: v(c.desc),
      counterparty: v(c.location).nullIfEmpty,
      status: BillStatus.completed,
      sourceFile: fn,
      createdAt: now,
      updatedAt: now,
    );
  }

  String _uid() {
    final r = Random();
    const c = 'abcdef0123456789';
    return List.generate(16, (_) => c[r.nextInt(c.length)]).join();
  }
}

class _Cols {
  final int date, desc, location, income, expense;
  const _Cols(
      {required this.date,
      required this.desc,
      required this.location,
      required this.income,
      required this.expense});
}
