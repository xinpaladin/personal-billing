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
  bool canParse(String filePath, List<String> headers);
  Future<ParseResult> parse(String filePath);
}

class ParserRegistry {
  final List<BillParser> _parsers;

  ParserRegistry(this._parsers);

  BillParser? detect(String filePath, List<String> headers) {
    for (final parser in _parsers) {
      if (parser.canParse(filePath, headers)) return parser;
    }
    return null;
  }

  BillParser parserFor(BillSource source) {
    for (final parser in _parsers) {
      if (parser.source == source) return parser;
    }
    throw ParseException('No parser found', fileName: source.name);
  }

  List<BillParser> get parsers => List.unmodifiable(_parsers);
}

List<List<dynamic>> readCsv(String filePath) {
  final content = _readFileContent(filePath);
  return Csv().decode(content);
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
