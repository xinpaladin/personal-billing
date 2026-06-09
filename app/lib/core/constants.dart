enum BillSource {
  wechat,
  alipay,
  abc,
  boc,
  icbc,
  bocom,
  citic,
  pingan,
  unionpay,
  manual,
}

enum BillDirection { income, expense, transfer }

enum BillStatus { pending, completed, failed }

enum AssetType {
  bankAccount,
  alipayBalance,
  wechatBalance,
  investment,
  cash,
  realEstate,
  other,
}

enum ImportStatus { importing, done, partialFail, rolledBack }

enum SnapshotSource { manual, synced }

const defaultCurrency = 'CNY';
