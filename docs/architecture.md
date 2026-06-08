# 系统架构说明

**版本**：2.0
**变更**：技术栈从 Tauri+React Native → Flutter；服务端从 Node.js+Fastify → Python+FastAPI
**关联**：[SRS.md](./SRS.md) · [data-model.md](./data-model.md) · [decisions.md](./decisions.md) · [changelog.md](./changelog.md)

---

## 1. 架构目标

- **本地优先**：客户端 SQLite 为主副本，离线完全可用
- **多端一致**：桌面 + App 经云端同步保持数据一致
- **隐私优先**：服务端负责认证与存加密数据，**不可解密**用户财务明文
- **可扩展解析**：新增银行/支付渠道仅增 Parser 类，不改核心模型
- **单代码库**：Flutter 单一代码库覆盖全部 5 个平台
- **可测试**：合并、打标、Parser、同步协议均可独立测试

---

## 2. 总体拓扑

```mermaid
flowchart TB
    subgraph clients [Clients — Single Flutter Codebase]
        Desktop[Flutter Desktop<br/>macOS / Windows / Linux]
        Mobile[Flutter Mobile<br/>iOS / Android]
    end

    subgraph clientStack [Client Stack]
        UI[Material 3 UI]
        State[Riverpod State]
        Domain[Business Logic<br/>Parsers / Tagger / Sync]
        LocalDB[(drift / SQLite)]
        SyncClient[Sync Client]
    end

    subgraph cloud [Cloud Server — FastAPI]
        API[REST API]
        AuthSvc[Auth Service<br/>JWT]
        SyncSvc[Sync Service]
        PG[(PostgreSQL)]
        OSS[(Encrypted Blobs)]
    end

    Desktop --> UI
    Mobile --> UI
    UI --> State
    State --> Domain
    Domain --> LocalDB
    Domain --> SyncClient
    SyncClient -->|HTTPS + JWT| API
    API --> AuthSvc
    API --> SyncSvc
    AuthSvc --> PG
    SyncSvc --> PG
    SyncSvc --> OSS
```

---

## 3. 仓库结构

```
personal-billing/
├── app/                         # Flutter 应用
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart             # MaterialApp, 主题, go_router
│   │   ├── core/                # 常量（枚举）、异常、扩展
│   │   ├── data/                # drift 表定义、freezed 模型、仓库实现
│   │   ├── domain/              # parser/（各银行解析器）、tagger/（自动标签）、sync/
│   │   ├── features/            # dashboard/ bills/ assets/ tags/ settings/ auth/
│   │   └── shared/              # 共享 Widget
│   ├── test/
│   ├── ios/ android/ macos/ windows/ linux/
│   └── pubspec.yaml
├── server/                      # FastAPI 云端服务
│   ├── app/
│   │   ├── api/                 # 路由处理
│   │   ├── models/              # SQLAlchemy 模型
│   │   ├── schemas/             # Pydantic schemas
│   │   ├── services/            # 业务逻辑
│   │   └── core/                # 配置、安全、依赖注入
│   ├── tests/
│   └── requirements.txt
└── docs/
```

---

## 4. 逻辑分层（客户端）

```mermaid
flowchart TB
    subgraph presentation [Presentation]
        Screens[Feature Screens]
        Widgets[Shared Widgets]
    end

    subgraph state [State Management]
        Providers[Riverpod Providers]
    end

    subgraph domain [Domain — Pure Dart]
        Parsers[Bill Parsers]
        Tagger[Tag Engine]
        Sync[Sync Client]
    end

    subgraph data [Data]
        DB[drift Database]
        Models[Freezed Models]
        Repos[Repositories]
    end

    presentation --> state
    state --> domain
    domain --> data
```

### 4.1 依赖规则

| 层 | 可依赖 | 不可依赖 |
|----|--------|----------|
| Domain | 无外部框架 | UI、DB 驱动、HTTP |
| Data | Domain | UI |
| State (Riverpod) | Domain、Data | UI Widget |
| Presentation | State、Domain models | 直接访问 DB |

---

## 5. 云端服务架构

### 5.1 职责边界

| 模块 | 职责 | 不做什么 |
|------|------|----------|
| AuthService | 注册、登录、刷新 token、设备注册/撤销 | 不接触财务明文 |
| SyncService | 上传/下载加密数据、版本管理 | 不解密 blob |
| UserStore (PG) | 用户、设备、会话元数据 | 不存 Transaction 明文 |
| BlobStore | 加密同步包 | 无密钥无法读取内容 |

### 5.2 认证流程

```mermaid
sequenceDiagram
    participant Client
    participant API as FastAPI
    participant Auth
    participant PG

    Client->>API: POST /auth/register
    API->>Auth: createUser
    Auth->>PG: insert user
    Auth-->>Client: accessToken + refreshToken

    Client->>API: POST /auth/login (deviceInfo)
    API->>Auth: validate + registerDevice
    Auth->>PG: upsert device
    Auth-->>Client: tokens
```

### 5.3 同步流程

```mermaid
sequenceDiagram
    participant Client
    participant LocalDB
    participant SyncClient
    participant API as FastAPI
    participant PG

    Client->>LocalDB: 本地变更
    SyncClient->>API: POST /sync/push
    API->>PG: store sync records
    API-->>SyncClient: server timestamp

    SyncClient->>API: GET /sync/pull?since={ts}
    API->>PG: query changes
    API-->>SyncClient: diff records
    SyncClient->>LocalDB: merge (last-write-wins)
```

---

## 6. 模块职责

| 模块 | 位置 | 职责 |
|------|------|------|
| core | `app/lib/core/` | 枚举（BillSource、BillDirection、AssetType 等）、异常、扩展 |
| data | `app/lib/data/` | drift 数据库定义、freezed 模型、Repository 实现 |
| domain/parser | `app/lib/domain/parser/` | BillParser 接口 + 各银行/支付机构实现 |
| domain/tagger | `app/lib/domain/tagger/` | 关键词规则引擎、自动打标 |
| domain/sync | `app/lib/domain/sync/` | HTTP 同步客户端、冲突解决 |
| features | `app/lib/features/` | 各功能模块（dashboard/bills/assets/tags/settings/auth） |
| server | `server/` | FastAPI 路由、Auth/Sync 服务、Pydantic schema |

---

## 7. Parser 插件体系

### 7.1 接口

```dart
abstract class BillParser {
  BillSource get source;
  bool canParse(String filePath, List<String> headers);
  Future<List<UnifiedBill>> parse(String filePath);
}
```

新增银行只需实现 `BillParser` 子类 + 字段映射表，注册到 `ParserRegistry`。

### 7.2 导入时序

```mermaid
sequenceDiagram
    participant User
    participant ImportService
    participant Parser
    participant LocalDB
    participant SyncClient

    User->>ImportService: selectFile()
    ImportService->>Parser: canParse → parse
    Parser-->>ImportService: List<UnifiedBill>
    ImportService->>LocalDB: insert bills + importRecord
    ImportService->>SyncClient: queuePush
```

---

## 8. 去重与合并

| confidence | 行为 |
|------------|------|
| same refNo + amount + time diff < 1min | 自动合并 |
| same amount + similar counterparty + diff < 1h | 建议合并（需用户确认） |
| different refNo / amount / diff > 24h | 保持独立 |

---

## 9. 客户端技术映射（五平台统一）

| 能力 | 技术 |
|------|------|
| UI | Flutter Material 3 |
| 路由 | go_router |
| 状态管理 | Riverpod 2 |
| 本地数据库 | drift (SQLite ORM) |
| 文件选择 | file_picker |
| 图表 | fl_chart |
| HTTP 客户端 | dio |
| 安全存储 | flutter_secure_storage |
| 测试 | flutter_test + mocktail |

---

## 10. 安全架构

| 层级 | 措施 |
|------|------|
| 客户端静态 | SQLite WAL 模式；可选 sqlcipher 加密 |
| 传输 | HTTPS；JWT 短有效期 + refresh rotation |
| 云端存储 | 加密 blob；PG 不存 PII 财务字段 |
| 运行时 | 日志不含卡号/完整流水号 |
| 应用锁 | 可选 PIN / 生物识别 |

---

## 11. 关键界面

| 屏幕 | 功能 |
|------|------|
| 登录/注册 | 账号认证、设备注册 |
| 仪表盘 | 净资产、本月收支、最近交易 |
| 导入 | 选来源 → 选文件 → 预览 → 确认 |
| 交易列表 | 筛选/搜索/编辑标签 |
| 标签管理 | CRUD、规则配置 |
| 资产管理 | 账户余额、资产录入、快照 |
| 分析 | 资产分布、变化、收入、花销 |
| 设置 | 同步、备份、设备管理 |

---

## 12. API 概要（服务端）

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/auth/register` | 注册 |
| POST | `/auth/login` | 登录 + 设备注册 |
| POST | `/auth/refresh` | 刷新 token |
| POST | `/auth/logout` | 登出 |
| GET | `/devices` | 设备列表 |
| DELETE | `/devices/:id` | 撤销设备 |
| POST | `/sync/push` | 推送本地变更 |
| GET | `/sync/pull` | 拉取远端变更 |
