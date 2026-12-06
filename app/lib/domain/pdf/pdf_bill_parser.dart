import '../../core/constants.dart';
import '../../core/exceptions.dart';
import '../parser/bill_parser.dart';
import 'pdf_opener.dart';

abstract class PdfBillParser {
  BillSource get source;
  ParseResult parse(String text, String fileName);
}

class PdfParserRegistry {
  final Map<BillSource, PdfBillParser> _parsers;

  PdfParserRegistry(List<PdfBillParser> parsers)
      : _parsers = {for (final parser in parsers) parser.source: parser};

  ParseResult parse(PdfOpened opened, BillSource source, String fileName) {
    final parser = _parsers[source];
    if (parser == null) {
      throw ParseException('该来源暂不能解析 PDF', fileName: fileName);
    }
    return parser.parse(opened.text, fileName);
  }
}
