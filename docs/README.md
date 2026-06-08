# Docs 导航

personal-billing 文档索引。推荐按以下顺序阅读。

## 快速入门

1. **[SRS.md](./SRS.md)** — 软件需求规格。系统功能、用户场景、验收标准。
2. **[architecture.md](./architecture.md)** — 系统架构。总体拓扑、分层设计、模块职责、API 概要。

## 深入阅读

3. **[data-model.md](./data-model.md)** — 数据模型。枚举、ER 图、SQLite/PostgreSQL 表结构。
4. **[decisions.md](./decisions.md)** — 技术决策记录（ADR）。选型理由与备选方案。
5. **[phasing.md](./phasing.md)** — 交付分期。P0-P3 范围、验收清单、风险矩阵。

## 变更记录

6. **[changelog.md](./changelog.md)** — Bug 修复、架构变更、重要更新。

## 约定

- 技术栈：Flutter (Dart) + FastAPI (Python) + PostgreSQL
- 枚举定义以 `data-model.md` 为准
- 架构图、API 端点以 `architecture.md` 为准
- 冲突时以各文档独立声明为准（如 ADR 覆盖架构文档）
