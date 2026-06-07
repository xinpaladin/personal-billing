# 技术决策记录（ADR 汇总）

本文档记录 personal-billing 项目已确认的关键架构与技术选型。后续变更应在此追加条目并说明理由。

---

## ADR-001：运行形态

| 项 | 决策 |
|----|------|
| 客户端 | **桌面应用 + App 端**（**不含 Web 端**） |
| 桌面 | **Tauri 2 + React + TypeScript**（Windows / macOS / Linux） |
| 移动 | **React Native (Expo) + TypeScript**（iOS / Android） |
| 云端 | **自建服务端**：用户认证 + 多端数据同步 |
| 数据策略 | **本地优先**；离线可用；联网后与云端同步 |
| 云能力 | 认证与同步为**核心能力**（Phase 1 起建立基础，Phase 2 完善多端） |

**理由**：桌面适合账单导入、报表分析与大量数据操作；App 满足移动查看；统一云端账号实现多端一致，同时本地库保障离线体验。

**变更记录（2026-06）**：移除 Web 端；云同步从「可选 Phase 3 WebDAV」改为「自建云端认证 + 同步服务」。

---

## ADR-002：技术栈

| 层级 | 选型 | 备选（未选） |
|------|------|--------------|
| Monorepo | **pnpm + Turborepo** | npm workspaces |
| 桌面 | **Tauri 2 + React + TypeScript** | Electron |
| App | **React Native (Expo) + TypeScript** | Flutter |
| 服务端 | **Node.js + Fastify + TypeScript** | NestJS、Go |
| 服务端 DB | **PostgreSQL**（账号、设备、同步元数据） | MySQL |
| 对象存储 | **S3 兼容**（MinIO / 云 OSS）存加密同步包 | 仅存 PG BYTEA |
| 共享 Domain | **`@personal-billing/core`（TS 包）** | 各端重复实现 |
| 客户端 DB | **SQLite + SQLCipher** | Realm |
| 图表 | **ECharts**（桌面）；App 可用 WebView 或 RN 图表库 | Recharts |
| 测试 | **Vitest**（core/parsers/server）；Maestro/Detox（App E2E） | Jest |

**桌面选 Tauri 而非 Electron 的理由**：

- 原生 SQLite / SQLCipher 集成更直接，适合大体量流水
- 包体小、内存占用低，适合长期运行的个人财务工具

**App 选 React Native 的理由**：

- 与桌面共享 `@personal-billing/core` 及 Parser 逻辑
- Expo 对文件导入、SQLite、安全存储有成熟方案

**首期交付顺序**：桌面 + core + 云端认证/同步骨架 → App 端 → 扩展 Parser 与合并能力。

---

## ADR-003：账单导入方式

| 阶段 | 方式 |
|------|------|
| Phase 1–2 | 用户从各渠道 **导出文件**（CSV / Excel / PDF）后 **手动选择文件**导入 |
| Phase 3 | 预留 **`ImportProvider` 插件接口**，可扩展 API / 自动化（不做未经授权爬取） |

**理由**：合规优先；各银行无统一开放 API，文件导出是最稳定、用户可控的入口。

---

## ADR-004：云端认证与同步

| 项 | 决策 |
|----|------|
| 认证 | 邮箱 + 密码注册/登录；JWT access + refresh token；可选 Phase 2 手机验证码 |
| 多设备 | 每设备注册 `deviceId`；登录态与设备绑定，可远程撤销 |
| 同步模型 | **本地 SQLite 为主副本**；变更增量 + 周期性加密快照上传云端 |
| 加密 | **端到端**：财务明文不出客户端；云端仅存 **用户密钥加密** 的 sync blob |
| 密钥 | 由 **用户主密码 / 恢复短语** 派生（服务端不可解密业务数据） |
| 冲突 | 实体级 `updatedAt` + `deviceId` 合并；无法自动合并时 **用户选择** |
| 服务端可见数据 | 账号元数据、设备列表、blob 版本号与大小；**不可见** 交易/账户明文 |

**理由**：用户明确要求保留云端服务器用于认证与多端同步；E2E 加密满足隐私诉求。

**已废弃**：WebDAV 作为首选同步方案（ADR-004 旧版）。

---

## ADR-005：「云支付」机构定义

| 项 | 决策 |
|----|------|
| README「云支付」 | 定义为 **银联云闪付（UnionPay QuickPass）** |
| 实现前验证 | 收集真实导出样本，确认 CSV/Excel 列结构与 PDF 可用性 |
| Parser ID | `unionpay_quickpass` |

若后续发现 README 意指其他机构，新增独立 Parser，不修改本 ID。

---

## ADR-006：用户与认证

| 阶段 | 决策 |
|------|------|
| Phase 1 | 注册/登录/登出/刷新 token；桌面端必须登录后使用（可「离线只读已同步数据」） |
| Phase 2 | App 登录；多设备同步闭环；设备管理（查看/踢出） |
| 应用锁 | 客户端可选 PIN / 生物识别（与云端账号独立） |

---

## ADR-007：Parser 开发与测试约定

- 每个来源 **独立 npm 包**：`@personal-billing/parser-wechat` 等
- 必须包含 **golden file 测试**（脱敏样例 → 期望 `TransactionDraft[]`）
- 样例文件放 `packages/parsers/<name>/fixtures/`，**不得提交含真实 PII 的文件**
- Parser 版本字段 `parserVersion` 写入 `ImportBatch`

---

## 待后续决策（不阻塞文档与 MVP）

- 同步采用「仅加密快照」还是「增量 op log + 快照」——建议 MVP 用快照，Phase 2 引入增量
- 标签规则是否引入 LLM 辅助分类（当前：关键词 + 正则）
- PDF 解析是否引入 OCR 兜底（当前：优先 CSV/Excel）
