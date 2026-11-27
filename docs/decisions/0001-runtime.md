# ADR-001：运行形态

状态：有效。其中「当前就要自建云端、做多端同步」被 [0012-current-product-scope.md](./0012-current-product-scope.md) 取代。桌面 + App、不含 Web、本地优先继续有效。

| 项 | 决策 |
|----|------|
| 客户端 | **桌面应用 + App 端**（**不含 Web 端**） |
| 桌面 | **Flutter**（macOS / Windows / Linux） |
| 移动 | **Flutter**（iOS / Android） |
| 云端 | **自建服务端**：用户认证 + 多端数据同步 |
| 数据策略 | **本地优先**（local-first）；离线完全可用；联网后与云端同步 |

**理由**：Flutter 单代码库覆盖全部 5 个平台，避免了 Tauri (Rust+React) + React Native (JS) 多套技术栈的维护成本。桌面适合账单导入、报表分析与大量数据操作；App 满足移动查看；统一云端账号实现多端一致。

**变更记录**：
- v1.0：初始 Tauri + React Native 方案
- v2.0（2026-06）：全面迁移至 Flutter（Dart-only）；服务端从 Node.js+Fastify → Python+FastAPI
