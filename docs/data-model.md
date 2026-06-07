# 数据模型

**版本**：1.1
**变更**：增加客户端同步状态表与服务端 PostgreSQL 模型  
**关联**：[SRS.md](./SRS.md) · [architecture.md](./architecture.md)

---

## 1. 枚举定义

### SourceProvider（账单来源）

| 值 | 说明 |
|----|------|
| `wechat` | 微信支付 |
| `alipay` | 支付宝 |
| `unionpay_quickpass` | 银联云闪付 |
| `abc` | 农业银行 |
| `boc` | 中国银行 |
| `icbc` | 工商银行 |
| `bocom` | 交通银行 |
| `citic` | 中信银行 |
| `pingan` | 平安银行 |
| `manual` | 手动录入 |
| `unknown` | 未识别 |

### AccountType

| 值 | 说明 |
|----|------|
| `bank_card` | 银行卡 |
| `e_wallet` | 第三方支付钱包 |
| `cash` | 现金 |
| `credit` | 信用卡 |
| `other` | 其他 |

### TransactionDirection

| 值 | 说明 |
|----|------|
| `income` | 收入 |
| `expense` | 支出 |
| `transfer` | 转账（内部或跨账户） |

### TransactionType

| 值 | 说明 |
|----|------|
| `payment` | 支付消费 |
| `refund` | 退款 |
| `transfer` | 转账 |
| `fee` | 手续费 |
| `other` | 其他 |

### MergeGroupStatus

| 值 | 说明 |
|----|------|
| `pending` | 待用户确认 |
| `auto_merged` | 自动合并 |
| `manual_merged` | 用户手动合并 |
| `rejected` | 用户标记非重复 |
| `reverted` | 已撤销合并 |

### AssetCategory

| 值 | 说明 |
|----|------|
| `real_estate` | 房产 |
| `financial` | 理财/基金 |
| `stock` | 股票 |
| `vehicle` | 车辆 |
| `other` | 其他 |

---

## 2. ER 关系

```mermaid
erDiagram
    Account ||--o{ Transaction : contains
    ImportBatch ||--o{ Transaction : produces
    Transaction }o--o{ Tag : tagged
    Transaction ||--o| MergeGroup : belongs
    MergeGroup ||--o{ MergeCandidate : has
    Asset ||--o{ AssetSnapshot : tracks
    Tag ||--o{ TagRule : rules

    Account {
        text id PK
        text name
        text type
        text provider
        text currency
        text lastFour
        integer sortOrder
        text createdAt
        text updatedAt
    }

    Transaction {
        text id PK
        text accountId FK
        text occurredAt
        real amount
        text direction
        text type
        text counterparty
        text description
        text currency
        text sourceProvider
        text sourceRef
        text rawPayload
        text primaryTagId FK
        text mergeGroupId FK
        text mergedIntoId FK
        integer manual
        text importBatchId FK
        text createdAt
        text updatedAt
    }

    Tag {
        text id PK
        text name
        text color
        text parentId FK
        integer sortOrder
        text createdAt
        text updatedAt
    }

    MergeGroup {
        text id PK
        text status
        real confidence
        text primaryTransactionId FK
        text createdAt
        text updatedAt
    }
```

---

## 3. 表结构（SQLite）

### 3.1 accounts

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID v4 |
| name | TEXT | NOT NULL | 显示名，如「工行储蓄卡」 |
| type | TEXT | NOT NULL | AccountType |
| provider | TEXT | | SourceProvider，可空（现金） |
| currency | TEXT | NOT NULL DEFAULT 'CNY' | ISO 4217 |
| last_four | TEXT | | 卡号后四位（脱敏） |
| opening_balance | REAL | DEFAULT 0 | 期初余额 |
| sort_order | INTEGER | DEFAULT 0 | 排序 |
| created_at | TEXT | NOT NULL | ISO 8601 UTC |
| updated_at | TEXT | NOT NULL | ISO 8601 UTC |

### 3.2 transactions

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID v4 |
| account_id | TEXT | NOT NULL FK | → accounts.id |
| occurred_at | TEXT | NOT NULL | ISO 8601，本地时区存储为带 offset |
| amount | REAL | NOT NULL CHECK(amount >= 0) | 绝对值，2 位小数 |
| direction | TEXT | NOT NULL | TransactionDirection |
| type | TEXT | NOT NULL | TransactionType |
| counterparty | TEXT | | 交易对方 |
| description | TEXT | | 摘要 |
| currency | TEXT | NOT NULL DEFAULT 'CNY' | |
| source_provider | TEXT | NOT NULL | SourceProvider |
| source_ref | TEXT | | 源流水号/行 hash |
| raw_payload | TEXT | | JSON 字符串 |
| primary_tag_id | TEXT | FK | → tags.id |
| merge_group_id | TEXT | FK | → merge_groups.id |
| merged_into_id | TEXT | FK | → transactions.id，非空则统计排除 |
| manual | INTEGER | NOT NULL DEFAULT 0 | 0/1 |
| import_batch_id | TEXT | FK | → import_batches.id |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

**唯一约束**：`UNIQUE(source_provider, source_ref) WHERE source_ref IS NOT NULL` — 幂等导入。

### 3.3 transaction_tags（多对多）

| 列 | 类型 | 约束 |
|----|------|------|
| transaction_id | TEXT | PK FK |
| tag_id | TEXT | PK FK |

### 3.4 tags

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| name | TEXT | NOT NULL UNIQUE | |
| color | TEXT | NOT NULL DEFAULT '#64748b' | HEX |
| parent_id | TEXT | FK | 自引用 |
| sort_order | INTEGER | DEFAULT 0 | |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.5 tag_rules

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| tag_id | TEXT | NOT NULL FK | |
| priority | INTEGER | NOT NULL DEFAULT 0 | 越大越优先 |
| match_field | TEXT | NOT NULL | counterparty / description / combined |
| pattern | TEXT | NOT NULL | |
| is_regex | INTEGER | NOT NULL DEFAULT 0 | |
| enabled | INTEGER | NOT NULL DEFAULT 1 | |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.6 import_batches

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| source_provider | TEXT | NOT NULL | |
| filename | TEXT | NOT NULL | 原始文件名 |
| parser_version | TEXT | NOT NULL | |
| status | TEXT | NOT NULL | pending / completed / partial / failed |
| total_rows | INTEGER | | |
| success_rows | INTEGER | | |
| error_rows | INTEGER | | |
| period_start | TEXT | | |
| period_end | TEXT | | |
| account_hint | TEXT | | |
| error_details | TEXT | | JSON ParseError[] |
| created_at | TEXT | NOT NULL | |

### 3.7 merge_groups

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| status | TEXT | NOT NULL | MergeGroupStatus |
| confidence | REAL | | |
| primary_transaction_id | TEXT | FK | |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.8 merge_candidates

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| merge_group_id | TEXT | NOT NULL FK | |
| transaction_id | TEXT | NOT NULL FK | |
| score_breakdown | TEXT | | JSON 各信号得分 |

### 3.9 assets

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| name | TEXT | NOT NULL | |
| category | TEXT | NOT NULL | AssetCategory |
| currency | TEXT | NOT NULL DEFAULT 'CNY' | |
| notes | TEXT | | |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.10 asset_snapshots

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| asset_id | TEXT | NOT NULL FK | |
| value | REAL | NOT NULL | |
| valued_at | TEXT | NOT NULL | 估值日期 |
| created_at | TEXT | NOT NULL | |

### 3.11 app_settings

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| key | TEXT | PK | |
| value | TEXT | NOT NULL | JSON |

常用 key：`merge.autoThreshold`、`merge.reviewThreshold`、`merge.windowHours`、`sync.lastPushedVersion`、`sync.lastPulledVersion`。

### 3.12 audit_logs

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | |
| action | TEXT | NOT NULL | import / merge / backup / restore |
| entity_type | TEXT | | |
| entity_id | TEXT | | |
| metadata | TEXT | | JSON，无 PII |
| created_at | TEXT | NOT NULL | |

### 3.13 sync_state（客户端）

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | 固定 `default` |
| user_id | TEXT | NOT NULL | 云端用户 ID |
| last_pushed_version | INTEGER | DEFAULT 0 | 上次成功推送的 syncVersion |
| last_pulled_version | INTEGER | DEFAULT 0 | 上次成功拉取的 syncVersion |
| last_sync_at | TEXT | | ISO 8601 |
| pending_push | INTEGER | DEFAULT 0 | 是否有未推送本地变更 |

---

## 3B. 服务端数据模型（PostgreSQL）

> 服务端 **不存储** Transaction 等业务明文，仅账号、设备与同步元数据；blob 正文存 S3。

### users

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | UUID | PK | |
| email | TEXT | NOT NULL UNIQUE | |
| password_hash | TEXT | NOT NULL | bcrypt / argon2 |
| created_at | TIMESTAMPTZ | NOT NULL | |
| updated_at | TIMESTAMPTZ | NOT NULL | |

### devices

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | UUID | PK | |
| user_id | UUID | NOT NULL FK | |
| device_name | TEXT | NOT NULL | 如「MacBook Pro」 |
| platform | TEXT | NOT NULL | desktop / ios / android |
| last_seen_at | TIMESTAMPTZ | | |
| created_at | TIMESTAMPTZ | NOT NULL | |
| revoked_at | TIMESTAMPTZ | | 非空即已踢出 |

### refresh_tokens

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | UUID | PK | |
| user_id | UUID | NOT NULL FK | |
| device_id | UUID | NOT NULL FK | |
| token_hash | TEXT | NOT NULL | |
| expires_at | TIMESTAMPTZ | NOT NULL | |
| created_at | TIMESTAMPTZ | NOT NULL | |

### sync_blob_metadata

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | UUID | PK | |
| user_id | UUID | NOT NULL FK | |
| version | INTEGER | NOT NULL | 单调递增 |
| device_id | UUID | NOT NULL FK | 来源设备 |
| storage_key | TEXT | NOT NULL | S3 object key |
| checksum | TEXT | NOT NULL | SHA-256 of ciphertext |
| size_bytes | BIGINT | NOT NULL | |
| created_at | TIMESTAMPTZ | NOT NULL | |

**唯一约束**：`UNIQUE(user_id, version)`

---

---

## 4. 索引

```sql
CREATE INDEX idx_txn_account_occurred ON transactions(account_id, occurred_at DESC);
CREATE INDEX idx_txn_occurred ON transactions(occurred_at DESC);
CREATE INDEX idx_txn_primary_tag ON transactions(primary_tag_id);
CREATE INDEX idx_txn_merge_group ON transactions(merge_group_id);
CREATE INDEX idx_txn_merged_into ON transactions(merged_into_id);
CREATE INDEX idx_txn_source ON transactions(source_provider, source_ref);
CREATE INDEX idx_txn_import_batch ON transactions(import_batch_id);
CREATE INDEX idx_merge_groups_status ON merge_groups(status);
CREATE INDEX idx_asset_snapshots_asset ON asset_snapshots(asset_id, valued_at DESC);
```

---

## 5. TransactionDraft（Parser 输出，入库前）

Parser 产出 Draft，ImportService 补全 `id`、`accountId`、`importBatchId` 后写入。

```typescript
interface TransactionDraft {
  occurredAt: string;       // ISO 8601
  amount: number;
  direction: TransactionDirection;
  type: TransactionType;
  counterparty?: string;
  description?: string;
  currency?: string;        // default CNY
  sourceRef?: string;
  rawPayload?: Record<string, unknown>;
  accountHint?: string;     // 用于匹配或创建 Account
}
```

---

## 6. 日期与金额约定

| 项 | 格式 |
|----|------|
| 存储时间 | ISO 8601，`2026-06-08T14:30:00+08:00` |
| 展示日期 | `yyyy-MM-dd HH:mm`（中国用户本地时区） |
| 金额 | `decimal(18,2)` 语义；SQLite REAL + 应用层四舍五入 |
| 货币 | 默认 CNY；字段保留扩展 |

---

## 7. 数据库迁移策略

- 工具：`packages/db/migrations/` 顺序编号 `001_init.sql`、`002_*.sql`
- 版本表：`schema_migrations(version, applied_at)`
- 规则：
  - 只追加迁移，不修改已发布 migration
  - 破坏性变更需数据 backfill 脚本
  - CI 对空库 + 上一版本库跑迁移测试

---

## 8. 统计查询约定

- **有效交易**：`merged_into_id IS NULL`
- **收入**：`direction = 'income'` 且有效
- **支出**：`direction = 'expense'` 且有效
- **转账**：成对 MergeGroup 内只计 primary，或双端均标记 transfer 时不计入收支

---

## 9. 样例记录（合成数据）

```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "accountId": "660e8400-e29b-41d4-a716-446655440001",
  "occurredAt": "2026-06-08T12:30:00+08:00",
  "amount": 38.50,
  "direction": "expense",
  "type": "payment",
  "counterparty": "某某超市",
  "description": "微信支付-消费",
  "currency": "CNY",
  "sourceProvider": "wechat",
  "sourceRef": "wx-202606081230-abc123",
  "manual": false
}
```
