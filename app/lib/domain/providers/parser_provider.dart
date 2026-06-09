import 'package:riverpod/riverpod.dart';

import '../parser/bill_parser.dart';
import '../parser/wechat_parser.dart';
import '../parser/alipay_parser.dart';
import '../parser/abc_parser.dart';
import '../parser/boc_parser.dart';
import '../parser/icbc_parser.dart';
import '../parser/bocom_parser.dart';
import '../parser/citic_parser.dart';
import '../parser/pingan_parser.dart';
import '../parser/unionpay_parser.dart';

final parserRegistryProvider = Provider<ParserRegistry>((ref) {
  return ParserRegistry([
    WechatParser(),
    AlipayParser(),
    AbcParser(),
    BocParser(),
    IcbcParser(),
    BocomParser(),
    CiticParser(),
    PinganParser(),
    UnionpayParser(),
  ]);
});
