import 'package:csv/csv.dart';
import 'dart:io';
import 'dart:convert';

import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../../data/models/unified_bill.dart';

abstract class BillParser {
  BillSource get source;
  bool canParse(String filePath, List<String> headers);
  Future<List<UnifiedBill>> parse(String filePath);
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

  List<BillParser> get parsers => List.unmodifiable(_parsers);
}

List<List<dynamic>> readCsv(String filePath) {
  final content = _readFileContent(filePath);
  return const CsvToListConverter(eol: '\n').convert(content);
}

String _readFileContent(String filePath) {
  final bytes = File(filePath).readAsBytesSync();

  try {
    return utf8.decode(bytes);
  } on FormatException {
    try {
      return gbk.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }
}
