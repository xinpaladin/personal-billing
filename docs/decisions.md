# 技术决策记录（ADR 汇总）

本文档记录 personal-billing 项目已确认的关键架构与技术选型。后续变更应在此追加条目并说明理由。

---

## ADR-001：运行形态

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

---

## ADR-002：技术栈

| 层级 | 选型 | 备选（未选） |
|------|------|--------------|
| 客户端框架 | **Flutter 3.x (Dart 3)** | React Native, Tauri |
| 状态管理 | **Riverpod 2** | Provider, Bloc |
| 路由 | **go_router** | Navigator 2.0 |
| 本地数据库 | **drift (SQLite ORM)** | sqflite, floor |
| 图表 | **fl_chart** | syncfusion, ECharts |
| 服务端 | **Python + FastAPI** | Node.js+Fastify, Go |
| 服务端 DB | **PostgreSQL + SQLAlchemy** | MySQL |
| 认证 | **JWT access + refresh token** | OAuth2 |
| 测试 | **flutter_test + mocktail**；pytest（服务端） | |

**选 Flutter 而非 Tauri+React Native 的理由**：
- 单代码库覆盖全部平台，减少维护成本
- drift SQLite ORM 成熟稳定
- 个人项目不需要 Web 端，Flutter Web 短板不相关
- 中国 Flutter 生态活跃

**选 FastAPI 而非 Node.js+Fastify 的理由**：
- Python 生态在 OCR 和 AI 方面有天然优势
- FastAPI 自带 OpenAPI 文档，类型安全
- SQLAlchemy ORM 成熟稳定

---

## ADR-003：账单导入方式

| 阶段 | 方式 |
|------|------|
| P0-P1 | 用户从各渠道导出文件（CSV / Excel）后手动导入 |
| P2 | OCR 截图导入（客户端上传 → 服务端 PaddleOCR 解析） |

**理由**：合规优先；文件导出是最稳定、用户可控的入口。OCR 作为兜底方案。

---

## ADR-004：云端认证与同步

| 项 | 决策 |
|----|------|
| 认证 | 邮箱 + 密码注册/登录；JWT access + refresh token |
| 多设备 | 每设备注册 deviceId；登录态与设备绑定，可远程撤销 |
| 同步模型 | 本地 SQLite 为主副本；sync_queue → push/pull |
| 加密 | 端到端：财务明文不出客户端 |
| 冲突 | last-write-wins（updatedAt）；复杂冲突用户选择 |
| 服务端可见 | 账号元数据、设备列表、sync 记录；不可见财务明文 |

---

## ADR-005：云支付

| 项 | 决策 |
|----|------|
| 定义 | 银联云闪付（UnionPay QuickPass） |
| Parser ID | `unionpay_quickpass` |

---

## ADR-006：认证策略

| 阶段 | 决策 |
|------|------|
| P0-P1 | 本地模式优先：无需登录即可使用全部本地功能 |
| P2 | 云端注册/登录；同步需登录 |
| 应用锁 | 可选 PIN / 生物识别 |

---

## ADR-007：Parser 约定

- 每个来源独立 Parser 类，实现 BillParser 接口
- 必须 golden file 测试（脱敏样例 → UnifiedBill 列表）
- 样例文件放 app/test/fixtures/，禁止真实 PII
- 支持 UTF-8 和 GBK 编码自动检测
