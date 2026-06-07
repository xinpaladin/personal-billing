# 系统架构说明

**版本**：1.1  
**关联**：[SRS.md](./SRS.md) · [data-model.md](./data-model.md) · [decisions.md](./decisions.md)

---

## 1. 架构目标

- **本地优先**：客户端 SQLite 为主副本，离线可用
- **多端一致**：桌面 + App 经云端同步保持数据一致
- **隐私优先**：服务端负责认证与存加密 blob，**不可解密**用户财务明文
- **可扩展解析**：新增银行/支付渠道仅增 Parser 包，不改核心模型
- **跨端一致**：桌面与 App 共享 `@personal-billing/core` 领域逻辑
- **可测试**：合并、打标、Parser、同步协议均可单元/集成测试

---

## 2. 总体拓扑

```mermaid
flowchart TB
    subgraph clients [Clients]
        Desktop[Tauri_Desktop]
        Mobile[Expo_Mobile]
    end

    subgraph clientStack [Client_Stack]
        UI[React_UI]
        Core[@personal-billing/core]
        LocalDB[(SQLite_SQLCipher)]
        SyncClient[SyncClient]
    end

    subgraph cloud [Cloud_Server]
        API[Fastify_API]
        AuthSvc[AuthService]
        SyncSvc[SyncService]
        PG[(PostgreSQL)]
        OSS[(S3_Encrypted_Blobs)]
    end

    Desktop --> UI
    Mobile --> UI
    UI --> Core
    Core --> LocalDB
    Core --> SyncClient
    SyncClient -->|HTTPS_JWT| API
    API --> AuthSvc
    API --> SyncSvc
    AuthSvc --> PG
    SyncSvc --> PG
    SyncSvc --> OSS
```

---

## 3. 仓库结构（Monorepo）

```
personal-billing/
├── apps/
│   ├── desktop/             # Tauri + React
│   ├── mobile/              # Expo
│   └── server/              # Fastify API（认证 + 同步）
├── packages/
│   ├── core/                # @personal-billing/core
│   ├── db/                  # 客户端 SQLite schema、migrations
│   ├── sync/                # 同步协议、冲突合并、E2E 加密
│   ├── api-client/          # 服务端 API 类型与客户端 SDK
│   ├── parsers/
│   │   ├── wechat/
│   │   ├── alipay/
│   │   └── ...
│   └── ui/                  # 共享 design tokens（可选）
├── docs/
├── CLAUDE.md
└── turbo.json
```

---

## 4. 逻辑分层（客户端）

```mermaid
flowchart TB
    subgraph presentation [Presentation]
        DesktopUI[Desktop_React]
        MobileUI[Mobile_ReactNative]
    end

    subgraph application [Application]
        ImportUC[ImportUseCases]
        MergeUC[MergeUseCases]
        TagUC[TagUseCases]
        AuthUC[AuthUseCases]
        SyncUC[SyncUseCases]
        ReportUC[ReportUseCases]
    end

    subgraph domain [Domain]
        Models[Entities]
        Rules[Merge_Tag_Rules]
        Ports[Repository_Ports]
    end

    subgraph infrastructure [Infrastructure]
        LocalDB[(SQLite)]
        Parsers[Parser_Plugins]
        ApiClient[Cloud_ApiClient]
        Crypto[E2E_Crypto]
    end

    DesktopUI --> application
    MobileUI --> application
    application --> domain
    application --> infrastructure
```

### 4.1 依赖规则

| 层 | 可依赖 | 不可依赖 |
|----|--------|----------|
| Domain | 无外部框架 | UI、DB 驱动、HTTP |
| Application | Domain | 具体 DB / HTTP 实现 |
| Infrastructure | Domain、Application 端口 | UI |
| Presentation | Application | 直接访问 DB |

---

## 5. 云端服务架构

### 5.1 职责边界

| 模块 | 职责 | 不做什么 |
|------|------|----------|
| AuthService | 注册、登录、刷新 token、设备注册/撤销 | 不接触财务明文 |
| SyncService | 上传/下载加密 blob、版本号、设备 sync cursor | 不解密 blob |
| UserStore (PG) | 用户、设备、会话元数据 | 不存 Transaction 明文 |
| BlobStore (S3) | 加密 `.psync` 文件 | 无密钥无法读取内容 |

### 5.2 认证流程

```mermaid
sequenceDiagram
    participant Client
    participant API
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

    Client->>API: API calls (Authorization Bearer)
    API->>Auth: verify JWT
```

### 5.3 同步流程

```mermaid
sequenceDiagram
    participant Client
    participant LocalDB
    participant SyncClient
    participant API
    participant OSS

    Client->>LocalDB: 本地变更
    SyncClient->>LocalDB: export encrypted blob
    SyncClient->>API: PUT /sync/blobs (version, checksum)
    API->>OSS: store blob
    API-->>SyncClient: new syncVersion

    SyncClient->>API: GET /sync/blobs/latest
    API->>OSS: fetch blob
    API-->>SyncClient: encrypted blob
    SyncClient->>LocalDB: merge / replace per policy
```

### 5.4 同步包格式（`.psync`）

```
manifest.json       # syncVersion, deviceId, entityCounts, checksum, createdAt
database.delta      # Phase 2+: 增量 op；Phase 1 可为完整 SQLite 导出
```

整体由 **用户主密码派生密钥** AES-256-GCM 加密；服务端仅见密文。

---

## 6. 模块职责

| 模块 | 包名 | 职责 |
|------|------|------|
| core | `@personal-billing/core` | 实体、MergeRuleEngine、TagRuleEngine、用例 |
| db | `@personal-billing/db` | 客户端 SQLite、migrations |
| sync | `@personal-billing/sync` | E2E 加密、上传/download、冲突策略 |
| api-client | `@personal-billing/api-client` | OpenAPI 生成类型、Auth/Sync 客户端 |
| parsers | `@personal-billing/parser-*` | BillParser 插件 |
| server | `apps/server` | Fastify 路由、Auth、Sync 实现 |

---

## 7. Parser 插件体系

（契约不变，见 §7.1）

### 7.1 接口

```typescript
export interface BillParser {
  readonly provider: SourceProvider;
  readonly parserVersion: string;
  readonly supportedExtensions: readonly string[];
  parse(input: ParserInput): Promise<ParseResult>;
}
```

### 7.2 导入时序（客户端）

```mermaid
sequenceDiagram
    participant User
    participant ImportService
    participant Parser
    participant LocalDB
    participant SyncClient

    User->>ImportService: selectFile(provider)
    ImportService->>Parser: parse
    Parser-->>ImportService: ParseResult
    ImportService->>LocalDB: save batch + transactions
    ImportService->>SyncClient: schedulePush
```

---

## 8. 去重合并引擎

（逻辑不变，见原 §6 — 评分信号、阈值、合并语义）

| confidence | 行为 |
|------------|------|
| ≥ 0.9 | 自动合并 |
| 0.5 – 0.9 | 待用户确认 |
| < 0.5 | 独立交易 |

---

## 9. 客户端技术映射

| 能力 | 桌面 (Tauri) | App (Expo) |
|------|--------------|------------|
| UI | React | React Native |
| 路由 | React Router | Expo Router |
| 状态 | Zustand + TanStack Query | 同左 |
| DB | rusqlite / tauri-plugin-sql + SQLCipher | expo-sqlite + SQLCipher |
| 文件 | 原生对话框 | DocumentPicker |
| 图表 | ECharts | WebView ECharts 或 victory-native |
| 安全存储 | OS keychain + 主密码 | SecureStore + 主密码 |
| 同步 | `@personal-billing/sync` | 同左 |

---

## 10. 安全架构

| 层级 | 措施 |
|------|------|
| 客户端静态 | SQLCipher；主密码派生密钥 |
| 传输 | HTTPS；JWT 短有效期 + refresh rotation |
| 云端存储 | 仅加密 blob；PG 不存 PII 财务字段 |
| 运行时 | 日志不含卡号/完整流水号 |
| 应用锁 | 可选 PIN / 生物识别 |

---

## 11. 关键界面（桌面 / App 共用 IA）

| 屏幕 | 功能 |
|------|------|
| 登录/注册 | 账号认证、设备注册 |
| 仪表盘 | 净资产、本月收支、同步状态、待合并 |
| 导入 | 选来源 → 选文件 → 预览 → 确认 |
| 交易列表 | 筛选/搜索/编辑标签 |
| 待合并 | 候选组对比与操作 |
| 标签管理 | CRUD、规则配置 |
| 账户/资产 | 账户余额、资产录入 |
| 分析 | 资产分布、变化、收入、花销 |
| 设置 | 同步、备份、设备管理、合并阈值 |

---

## 12. API 概要（服务端）

| 方法 | 路径 | 说明 |
|------|------|------|
| POST | `/auth/register` | 注册 |
| POST | `/auth/login` | 登录 + 设备注册 |
| POST | `/auth/refresh` | 刷新 token |
| POST | `/auth/logout` | 登出当前设备 |
| GET | `/devices` | 设备列表 |
| DELETE | `/devices/:id` | 撤销设备 |
| GET | `/sync/status` | 当前 syncVersion |
| PUT | `/sync/blobs` | 上传加密 blob |
| GET | `/sync/blobs/latest` | 下载最新 blob |
| GET | `/sync/blobs/:version` | 下载指定版本 |
