import 'package:flutter_test/flutter_test.dart';
import 'package:personal_billing/core/constants.dart';
import 'package:personal_billing/core/exceptions.dart';
import 'package:personal_billing/domain/parser/alipay_parser.dart';
import 'package:personal_billing/domain/parser/bill_parser.dart';
import 'package:personal_billing/domain/parser/wechat_parser.dart';

void main() {
  late ParserRegistry registry;

  setUp(() {
    registry = ParserRegistry([
      WechatParser(),
      AlipayParser(),
    ]);
  });

  test('parserFor returns parser matching BillSource', () {
    expect(
      registry.parserFor(BillSource.wechat).source,
      BillSource.wechat,
    );
  });

  test('parserFor throws when no parser registered for source', () {
    expect(
      () => registry.parserFor(BillSource.manual),
      throwsA(
        isA<ParseException>().having(
          (e) => e.message,
          'message',
          'No parser found',
        ),
      ),
    );
  });
}