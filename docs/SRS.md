# 软件需求规格说明书（SRS）

**项目名称**：personal-billing 个人财务管理系统
**版本**：2.0
**状态**：已批准
**变更**：技术栈更新为 Flutter + FastAPI；移除 Tauri/React Native/Node.js
**关联文档**：[decisions.md](./decisions.md) · [architecture.md](./architecture.md) · [data-model.md](./data-model.md) · [phasing.md](./phasing.md) · [changelog.md](./changelog.md)

---

## 1. 引言

### 1.1 目的

本文档定义 personal-billing 的功能需求、非功能需求、用户场景与验收标准。

### 1.2 范围

面向 **中国个人用户** 的财务管理系统，支持：

- **桌面应用**与 **移动 App**（无 Web 端）
- **云端账号**与 **多端数据同步**
- 多银行及支付机构账单导入与统一建模
- 跨渠道去重合并与标签分类
- 账户、资产与手动交易管理
- 资产与收支分析视图
- 本地加密备份

### 1.3 定义与缩略语

| 术语 | 说明 |
|------|------|
| UnifiedBill | 统一后的单笔交易记录 |
| Parser | 将特定来源账单文件解析为 UnifiedBill 的策略类 |
| ImportRecord | 一次文件导入的批次记录 |
| BillSource | 账单来源枚举 |

---

## 2. 总体描述

### 2.1 产品视角

```mermaid
flowchart LR
    User[个人用户]
    Desktop[Flutter 桌面应用]
    App[Flutter 移动 App]
    Domain[业务逻辑层]
    LocalDB[(本地 SQLite)]
    CloudAPI[FastAPI 云端服务]
    PG[(PostgreSQL)]
    Files[账单文件]

    User --> Desktop
    User --> App
    User --> Files
    Desktop --> Domain
    App --> Domain
    Domain --> LocalDB
    Files --> Domain
    Domain -->|认证与同步| CloudAPI
    CloudAPI --> PG
```

### 2.2 用户特征

- 中国境内个人用户，使用微信/支付宝及多家银行卡
- 能自行导出账单文件
- 在 **桌面** 做导入与分析，在 **手机** 查看摘要
- 期望多设备数据一致，且云端不能看到财务明文

### 2.3 运行环境

| 端 | 环境 |
|----|------|
| 桌面 | Flutter；macOS 12+ / Windows 10+ / Linux |
| 移动 | Flutter；iOS 15+ / Android 8+ |
| 服务端 | Python FastAPI + PostgreSQL |
| 离线 | 完全离线可用；联网后后台同步 |

### 2.4 约束

- 不实现未经授权的银行/支付 API 抓取
- 仅处理用户自行导出的文件
- 服务端 **不得** 存储可解密的财务明文
- **不提供 Web 客户端**

---

## 3. 功能需求

### FR-01 账单导入与解析

| ID | 需求描述 | 优先级 |
|----|----------|--------|
| FR-01.1 | 支持文件导入：微信、支付宝、银联云闪付及 6 家银行 | P0-P2 |
| FR-01.2 | 每种来源独立 Parser（Strategy 模式），输出统一 UnifiedBill | P0 |
| FR-01.3 | 记录 ImportRecord（文件名、hash、行数、状态、错误详情） | P0 |
| FR-01.4 | 解析失败行可查看原因；部分成功模式 | P0 |
| FR-01.5 | 导入前预览笔数、日期范围 | P1 |
| FR-01.6 | 预留 OCR 导入（截图→服务端解析） | P2 |

### FR-02 统一账单模型

详见 [data-model.md](./data-model.md)。

### FR-03 账单去重与合并

- 同源去重（相同 referenceNo / fileHash）
- 跨渠道合并候选（相同金额 + 相近时间 + 相似交易对方）
- 手动合并 UI

### FR-04 标签与分类

- 预设系统标签（收入/支出分类）
- 关键词规则自动打标
- 用户自定义标签与规则
- 标签 CRUD

### FR-05 账户与资产管理

- Asset CRUD + AssetSnapshot 余额历史
- 手动录入交易
- 账户余额跟踪

### FR-06 数据分析视图

- 资产分布（饼图/柱状图）
- 资产变化（折线图）
- 收入分析（按标签/按月）
- 支出分析（按标签/按月）

### FR-07 本地备份

| ID | 需求描述 | 优先级 |
|----|----------|--------|
| FR-07.1 | 本地全量导出（JSON/CSV） | P0 |
| FR-07.2 | 从备份文件恢复 | P0 |

### FR-08 云端认证

| ID | 需求描述 | 优先级 |
|----|----------|--------|
| FR-08.1 | 邮箱 + 密码注册与登录 | P0 |
| FR-08.2 | JWT access/refresh token；自动刷新 | P0 |
| FR-08.3 | 登出；撤销当前设备会话 | P0 |
| FR-08.4 | 设备列表与远程踢出 | P1 |
| FR-08.5 | 忘记密码 / 重置 | P1 |

### FR-09 云端多端同步

| ID | 需求描述 | 优先级 |
|----|----------|--------|
| FR-09.1 | 本地变更后后台推送到云端 | P0 |
| FR-09.2 | 启动时从云端拉取最新数据 | P0 |
| FR-09.3 | 展示同步状态 | P0 |
| FR-09.4 | 冲突提示用户选择保留版本 | P1 |
| FR-09.5 | 服务端无法解密财务数据 | P0 |

---

## 4. 非功能需求

| ID | 类别 | 要求 |
|----|------|------|
| NFR-01 | 隐私 | 财务明文仅驻留客户端；云端 E2E 加密 |
| NFR-02 | 安全 | JWT 安全存储；日志无敏感字段 |
| NFR-03 | 性能 | 万级流水导入 < 3s |
| NFR-04 | 可扩展 | Parser 策略模式插件化 |
| NFR-05 | 可维护 | drift schema 版本化迁移 |
| NFR-06 | 合规 | 无未授权抓取 |
| NFR-07 | 本地化 | 中文 UI；CNY；yyyy-MM-dd HH:mm |
| NFR-08 | 可靠性 | 导入事务性；同步失败可重试 |
| NFR-09 | 可用性 | 完全离线可用 |

---

## 5. 用户角色

| 角色 | 说明 |
|------|------|
| 注册用户 | 拥有云端账号，可多端登录与同步 |
| 设备 | 桌面或 App 实例，绑定用户账号 |

---

## 6. 用户场景

### UC-01 注册并在桌面导入微信账单

1. 用户安装桌面应用，注册账号
2. 选择微信账单文件导入
3. 系统自动解析、去重、打标
4. 展示导入结果摘要

### UC-02 在 App 查看已同步数据

1. 用户安装 App，登录同一账号
2. App 拉取最新同步数据
3. 展示本月支出与最近交易

### UC-03 多设备冲突处理

1. 桌面与 App 离线各自编辑同一标签
2. 联网后同步检测到冲突
3. 用户在桌面选择保留版本

---

## 7. 外部接口

| 接口 | 类型 | 说明 |
|------|------|------|
| 账单文件 | 本地文件 | CSV / XLSX / 截图 |
| Cloud REST API | HTTPS + JWT | 认证与同步 |

---

## 8. 数据需求

客户端实体见 [data-model.md](./data-model.md)。
服务端实体：User、Device、RefreshToken、SyncRecord。

---

## 9. 验收总览

| 阶段 | 最低验收 |
|------|----------|
| P0 | Flutter 脚手架 + drift DB + 微信/支付宝 Parser + 手动录入 + 基础 UI |
| P1 | 自动标签引擎 + 资产管理 + 银行 Parser（ABC/BOC/ICBC） |
| P2 | 云端服务器（auth + sync）+ 其余银行 Parser + OCR |
| P3 | 可视化视图 + 备份/恢复 + 导入历史 UI |

详见 [phasing.md](./phasing.md)。

---

## 10. 需求追踪矩阵

| 需求 | 模块 | 测试 |
|------|------|------|
| FR-01 | domain/parser | golden test |
| FR-08 | server/auth | 集成测试 |
| FR-09 | domain/sync, server/sync | 集成 + E2E |
| FR-03 | domain/tagger | 单元测试 |
| FR-06 | features/dashboard | Widget 测试 |
