# ADR-010：以产品说明为当前范围

状态：废弃。被 [0011-keep-repo-tech-stack.md](./0011-keep-repo-tech-stack.md) 取代。

## 背景

产品说明规定当前产品是 Android 与 iOS 上的本地账单整理与消费分析。此前 ADR-001、ADR-002、ADR-004、ADR-006、ADR-008、ADR-009 把目标写成 Flutter 多端、账号、云端同步和端到端加密。

## 选项

1. 继续沿用上述决策，把产品说明改成与现有 Flutter 和 FastAPI 一致。
2. 保持产品说明，用一条新决定取代与之冲突的旧决定。仓库代码另行记录，不在本决定里修改。

## 决定

采用选项 2。

当前应该做到的范围：

- 客户端只有 Android 与 iOS。
- 数据在设备本地。不建设账号、云端服务和云同步。
- 账单解析、数据标准化、分类和统计使用独立的 TypeScript 模块。
- 金额用精确表示做财务计算。

本决定取代：

- [0001-runtime.md](./0001-runtime.md)
- [0002-tech-stack.md](./0002-tech-stack.md)
- [0004-auth-sync.md](./0004-auth-sync.md)
- [0006-auth-strategy.md](./0006-auth-strategy.md)
- [0008-delivery-scope.md](./0008-delivery-scope.md)
- [0009-e2e-encryption.md](./0009-e2e-encryption.md)

[0003-import.md](./0003-import.md) 与 [0007-parser.md](./0007-parser.md) 继续有效。产品说明没有规定云闪付的解析器 ID，[0005-unionpay.md](./0005-unionpay.md) 继续有效；它和代码枚举 `BillSource.unionpay` 的差异仍记在 `architecture/current.md`。

## 理由

产品说明是应该做到的行为。上述旧决定描述的是另一套已经写过代码的方案。

## 影响

- 目标结构写入 `architecture/target.md`。
- 路线图只保留产品说明中的三个阶段。
- `architecture/current.md` 继续记录仓库里的 Flutter 客户端和 FastAPI 服务，并标明哪些行为不符合产品说明。
- 本决定不修改代码。
