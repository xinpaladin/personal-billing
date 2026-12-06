# 术语表

状态：有效。

每一行是术语、本仓库里的代码或路径、业务含义。代码列以本仓库源码为准。代码里还没有的名字，代码列留空。

| 术语 | 代码或路径 | 业务含义 |
|------|------------|----------|
| 统一交易 | `UnifiedBill`，`app/lib/data/models/unified_bill.dart` | 各来源账单解析后的一笔交易 |
| 账单来源 | `BillSource`，`app/lib/core/constants.dart` | 微信、支付宝、银行、云闪付或手动录入。导入账单文件时由用户选定。枚举名即存储值 |
| 云闪付 | `BillSource.unionpay` | 银联云闪付来源 |
| 交易方向 | `BillDirection`，`app/lib/core/constants.dart` | `income` 收入、`expense` 支出、`transfer` 转账 |
| 交易状态 | `BillStatus`，`app/lib/core/constants.dart` | `pending`、`completed`、`failed` |
| 导入批次 | `ImportRecords`，`app/lib/data/database/database.dart` | 一次文件导入的记录，并记下该次的账单来源 |
| 导入状态 | `ImportStatus`，`app/lib/core/constants.dart` | `importing`、`done`、`partialFail`、`rolledBack` |
| 解析器 | `BillParser`，`app/lib/domain/parser/bill_parser.dart` | 某一个账单来源的字段提取。来源由调用者给定 |
| 解析注册表 | `ParserRegistry`，`app/lib/domain/parser/bill_parser.dart` | 按用户选定的账单来源，把账单文件解析为统一交易 |
| 标签 | `Tags`，`app/lib/data/database/database.dart` | 交易分类；系统预设或用户自定义 |
| 标签引擎 | `TagEngine`，`app/lib/domain/tagger/tag_engine.dart` | 按关键词规则自动打标 |
| 资产 | `Assets`，`app/lib/data/database/database.dart` | 账户或资产及其余额 |
| 资产类型 | `AssetType`，`app/lib/core/constants.dart` | 银行账户、支付余额、投资、现金、房产等 |
| 资产快照 | `AssetSnapshots`，`app/lib/data/database/database.dart` | 某一时刻的资产余额 |
| 快照来源 | `SnapshotSource`，`app/lib/core/constants.dart` | `manual` 或 `synced` |
| 合并检测 | `MergeDetector`，`app/lib/domain/merge/merge_detector.dart` | 找出可能重复的交易，供用户确认 |
| 默认货币 | `defaultCurrency`，`app/lib/core/constants.dart` | `CNY` |
| 精确金额 |  | 财务计算使用的精确金额。现行 `UnifiedBill.amount` 仍是 `double`，见 `architecture/current.md` |
| 同步队列 | `SyncQueue`，字段 `syncTable`，数据库列 `table_name` | 本地待上传变更；`payload` 为明文 JSON |
| 同步密码 | `SyncKeyService`，`app/lib/data/services/sync_key_service.dart` | 独立于账号密码、用来派生同步密钥的口令 |
| 同步盐 | `User.sync_key_salt`，`server/app/models/user.py` | 每用户 PBKDF2 盐，不是密钥 |
| 同步密文前缀 | `syncPayloadEncPrefix`，`app/lib/domain/sync/sync_crypto.dart` | 线上 payload 前缀 `enc:v1:` |
| 同步记录 | `SyncRecord`，`server/app/models/sync.py` | 服务端保存的同步变更，payload 为密文或历史明文 |
| 同步写入 | `SyncApplier`，`app/lib/data/services/sync_applier.dart` | 把 pull 下来的变更写入本地库 |
| 本地库 | `AppDatabase`，`app/lib/data/database/database.dart` | 客户端 drift / SQLite，`schemaVersion` 为 1 |
| 备份 | `BackupService`，`app/lib/data/services/backup_service.dart` | 本地数据导出与恢复 |
| PDF 打开 | `PdfOpener`，`app/lib/domain/pdf/pdf_opener.dart` | 打开 PDF 并抽出文字。加密文件需要密码 |
| PDF 密码 | `PdfPasswordStore`，`app/lib/domain/pdf/pdf_password_store.dart` | 按文件 SHA-256 保存的 PDF 密码，键前缀 `pdf-open:` |
| PDF 解析器 | `PdfBillParser`，`app/lib/domain/pdf/pdf_bill_parser.dart` | 把一份来源的 PDF 正文解析为统一交易。没有样本的来源不注册 |
| PDF 解析注册表 | `PdfParserRegistry`，`app/lib/domain/pdf/pdf_bill_parser.dart` | 按用户选定的来源找到 PDF 解析器 |
