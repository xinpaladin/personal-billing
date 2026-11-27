# ADR-007：Parser 约定

状态：有效。

- 每个来源独立 Parser 类，实现 BillParser 接口
- 必须 golden file 测试（脱敏样例 → UnifiedBill 列表）
- 样例文件放 app/test/fixtures/，禁止真实 PII
- 支持 UTF-8 和 GBK 编码自动检测
