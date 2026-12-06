import 'package:csv/csv.dart';
import 'package:gbk_codec/gbk_codec.dart';
import 'dart:io';
import 'dart:convert';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/models/unified_bill.dart';

class ParseResult {
  final List<UnifiedBill> bills;
  final List<ParseError> errors;

  const ParseResult({required this.bills, this.errors = const []});

  bool get hasErrors => errors.isNotEmpty;
}

class ParseError {
  final int rowIndex;
  final String message;
  final String? rawRow;

  const ParseError(
      {required this.rowIndex, required this.message, this.rawRow});

  @override
  String toString() => 'Row $rowIndex: $message';
}

abstract class BillParser {
  BillSource get source;
  Future<ParseResult> parse(String filePath);
}

class ParserRegistry {
  final List<BillParser> _parsers;

  ParserRegistry(this._parsers);

  /// Parses [filePath] with the parser for [source].
  ///
  /// Throws a [ParseException] when [source] has no file parser, the file
  /// is empty, the bytes are neither UTF-8 nor GBK, or a required column
  /// is missing. A bad data row stays in [ParseResult.errors].
  Future<ParseResult> parse(String filePath, BillSource source) {
    for (final parser in _parsers) {
      if (parser.source == source) return parser.parse(filePath);
    }
    throw ParseException('No parser found', fileName: filePath);
  }
}

List<List<dynamic>> readCsv(String filePath) {
  final content = _readFileContent(filePath);
  return Csv().decode(content);
}

/// Throws a [ParseException] when any required column index is negative.
void requireColumns(String filePath, Map<String, int> columns) {
  final missing = [
    for (final entry in columns.entries)
      if (entry.value < 0) entry.key,
  ];
  if (missing.isEmpty) return;
  throw ParseException(
    'Missing required columns: ${missing.join(', ')}',
    fileName: filePath,
  );
}

/// Finds the first header column whose text contains any of [names].
int findColumnIndex(List<String> headers, List<String> names) {
  for (final name in names) {
    final i = headers.indexWhere((h) => h.contains(name));
    if (i >= 0) return i;
  }
  return -1;
}

String _readFileContent(String filePath) {
  final bytes = File(filePath).readAsBytesSync();

  try {
    return utf8.decode(bytes);
  } on FormatException {
    try {
      return gbk.decode(bytes);
    } on FormatException {
      throw ParseException(
        'Cannot decode file encoding. Expected UTF-8 or GBK.',
        fileName: filePath,
      );
    }
  }
}
