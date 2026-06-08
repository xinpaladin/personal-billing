import 'package:riverpod/riverpod.dart';

import '../parser/bill_parser.dart';
import '../parser/wechat_parser.dart';
import '../parser/alipay_parser.dart';

final parserRegistryProvider = Provider<ParserRegistry>((ref) {
  return ParserRegistry([
    WechatParser(),
    AlipayParser(),
  ]);
});
