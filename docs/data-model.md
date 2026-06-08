# 数据模型

**版本**：2.0
**变更**：更新为 Flutter drift + FastAPI SQLAlchemy 模型；与设计规格对齐
**关联**：[SRS.md](./SRS.md) · [architecture.md](./architecture.md)

---

## 1. 枚举定义

### BillSource（账单来源）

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

### BillDirection

| 值 | 说明 |
|----|------|
| `income` | 收入 |
| `expense` | 支出 |
| `transfer` | 转账 |

### AssetType

| 值 | 说明 |
|----|------|
| `bank_account` | 银行账户 |
| `alipay_balance` | 支付宝余额 |
| `wechat_balance` | 微信余额 |
| `investment` | 投资理财 |
| `cash` | 现金 |
| `real_estate` | 房产 |
| `other` | 其他 |

### ImportStatus

| 值 | 说明 |
|----|------|
| `importing` | 导入中 |
| `done` | 完成 |
| `partial_fail` | 部分失败 |
| `rolled_back` | 已撤销 |

### SnapshotSource

| 值 | 说明 |
|----|------|
| `manual` | 手动录入 |
| `synced` | 同步获取 |

---

## 2. ER 关系

```mermaid
erDiagram
    ImportRecord ||--o{ UnifiedBill : imports
    UnifiedBill }o--o{ Tag : tagged
    Asset ||--o{ AssetSnapshot : tracks

    UnifiedBill {
        text id PK
        text importId FK
        text source
        text direction
        real amount
        text currency
        datetime transactionAt
        datetime bookedAt
        text description
        text counterparty
        text category
        text paymentMethod
        text referenceNo
        text status
        text rawData
        text sourceFile
        text notes
        datetime createdAt
        datetime updatedAt
    }

    ImportRecord {
        text id PK
        text source
        text originalName
        text storedPath
        int fileSize
        text fileHash
        int rowCount
        int importedCount
        int skippedCount
        text status
        text errors
        datetime importedAt
        datetime rolledBackAt
    }

    Tag {
        text id PK
        text name UK
        text icon
        text color
        text parentId FK
        bool isSystem
        datetime createdAt
    }

    Asset {
        text id PK
        text name
        text type
        real balance
        text currency
        text institution
        text accountNo
        bool isActive
        text notes
        datetime createdAt
        datetime updatedAt
    }

    AssetSnapshot {
        text id PK
        text assetId FK
        real balance
        datetime recordedAt
        text source
    }
```

---

## 3. 表结构（SQLite — drift）

### 3.1 bills

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID |
| import_id | TEXT | FK → import_records.id | 可空（手动录入） |
| source | TEXT | NOT NULL | BillSource 枚举值 |
| direction | TEXT | NOT NULL | BillDirection 枚举值 |
| amount | REAL | NOT NULL | 正数绝对值，元 |
| currency | TEXT | NOT NULL DEFAULT 'CNY' | |
| transaction_at | TEXT | NOT NULL | ISO 8601 |
| booked_at | TEXT | | 入账时间 |
| description | TEXT | NOT NULL | 交易描述 |
| counterparty | TEXT | | 交易对方 |
| category | TEXT | | 银行原始分类 |
| payment_method | TEXT | | 支付方式 |
| reference_no | TEXT | | 交易流水号 |
| status | TEXT | NOT NULL DEFAULT 'completed' | |
| raw_data | TEXT | | JSON，原始记录 |
| source_file | TEXT | | 来源文件名（反范式） |
| notes | TEXT | | 用户备注 |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.2 import_records

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID |
| source | TEXT | NOT NULL | BillSource |
| original_name | TEXT | NOT NULL | 原始文件名 |
| stored_path | TEXT | NOT NULL | 本地存储路径 |
| file_size | INTEGER | NOT NULL | 字节 |
| file_hash | TEXT | | SHA256 |
| row_count | INTEGER | NOT NULL | 文件行数 |
| imported_count | INTEGER | DEFAULT 0 | 实际导入 |
| skipped_count | INTEGER | DEFAULT 0 | 跳过（重复） |
| status | TEXT | NOT NULL | ImportStatus |
| errors | TEXT | | JSON，解析错误详情 |
| imported_at | TEXT | NOT NULL | |
| rolled_back_at | TEXT | | |

### 3.3 tags

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID |
| name | TEXT | NOT NULL UNIQUE | |
| icon | TEXT | | emoji |
| color | TEXT | | hex |
| parent_id | TEXT | FK → tags.id | 层级标签 |
| is_system | INTEGER | DEFAULT 0 | 系统预设 |
| created_at | TEXT | NOT NULL | |

### 3.4 bill_tags（多对多）

| 列 | 类型 | 约束 |
|----|------|------|
| bill_id | TEXT | PK FK → bills.id CASCADE |
| tag_id | TEXT | PK FK → tags.id CASCADE |

### 3.5 assets

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID |
| name | TEXT | NOT NULL | 显示名 |
| type | TEXT | NOT NULL | AssetType |
| balance | REAL | DEFAULT 0 | 当前余额 |
| currency | TEXT | DEFAULT 'CNY' | |
| institution | TEXT | | 银行/机构名 |
| account_no | TEXT | | 脱敏卡号 |
| is_active | INTEGER | DEFAULT 1 | |
| notes | TEXT | | |
| created_at | TEXT | NOT NULL | |
| updated_at | TEXT | NOT NULL | |

### 3.6 asset_snapshots

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | TEXT | PK | UUID |
| asset_id | TEXT | NOT NULL FK → assets.id CASCADE | |
| balance | REAL | NOT NULL | |
| recorded_at | TEXT | NOT NULL | 快照时间 |
| source | TEXT | NOT NULL | SnapshotSource |

### 3.7 sync_queue

| 列 | 类型 | 约束 | 说明 |
|----|------|------|------|
| id | INTEGER | PK AUTOINCREMENT | |
| table_name | TEXT | NOT NULL | |
| record_id | TEXT | NOT NULL | |
| action | TEXT | NOT NULL | insert/update/delete |
| payload | TEXT | NOT NULL | JSON |
| created_at | TEXT | NOT NULL | |

---

## 4. 服务端数据模型（PostgreSQL — SQLAlchemy）

> 服务端 **不存储** 财务明文，仅账号、设备与同步元数据。

### users

| 列 | 类型 | 约束 |
|----|------|------|
| id | UUID | PK |
| email | TEXT | NOT NULL UNIQUE |
| password_hash | TEXT | NOT NULL |
| created_at | TIMESTAMPTZ | NOT NULL |
| updated_at | TIMESTAMPTZ | NOT NULL |

### devices

| 列 | 类型 | 约束 |
|----|------|------|
| id | UUID | PK |
| user_id | UUID | NOT NULL FK → users.id |
| device_name | TEXT | NOT NULL |
| platform | TEXT | NOT NULL |
| last_seen_at | TIMESTAMPTZ | |
| created_at | TIMESTAMPTZ | NOT NULL |
| revoked_at | TIMESTAMPTZ | |

### refresh_tokens

| 列 | 类型 | 约束 |
|----|------|------|
| id | UUID | PK |
| user_id | UUID | NOT NULL FK → users.id |
| device_id | UUID | NOT NULL FK → devices.id |
| token_hash | TEXT | NOT NULL |
| expires_at | TIMESTAMPTZ | NOT NULL |
| created_at | TIMESTAMPTZ | NOT NULL |

### sync_records

| 列 | 类型 | 约束 |
|----|------|------|
| id | UUID | PK |
| user_id | UUID | NOT NULL FK → users.id |
| device_id | UUID | NOT NULL FK → devices.id |
| table_name | TEXT | NOT NULL |
| record_id | TEXT | NOT NULL |
| action | TEXT | NOT NULL |
| payload | TEXT | NOT NULL |
| server_ts | TIMESTAMPTZ | NOT NULL |

---

## 5. UnifiedBill（Parser 输出）

```dart
class UnifiedBill {
  final String id;
  final String? importId;
  final BillSource source;
  final BillDirection direction;
  final double amount;
  final String currency;
  final DateTime transactionAt;
  final DateTime? bookedAt;
  final String description;
  final String? counterparty;
  final String? category;
  final String? paymentMethod;
  final String? referenceNo;
  final BillStatus status;
  final String? rawData;
  final String? sourceFile;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

---

## 6. 日期与金额约定

| 项 | 格式 |
|----|------|
| 存储时间 | ISO 8601 |
| 展示日期 | `yyyy-MM-dd HH:mm`（本地时区） |
| 金额 | drift REAL 列；正数绝对值 |
| 货币 | 默认 CNY；字段保留扩展 |

---

## 7. 数据库迁移策略

- drift 内置迁移系统：`schemaVersion` 递增 + `MigrationStrategy`
- 规则：只追加迁移，不修改已发布版本
- 破坏性变更需数据迁移脚本

---

## 8. 统计查询约定

- **有效交易**：status = 'completed'
- **收入**：direction = 'income'
- **支出**：direction = 'expense'
- **转账**：direction = 'transfer'，不计入收入/支出分析

---

## 9. 样例记录（合成数据）

```json
{
  "id": "550e8400-e29b-41d4-a716-446655440000",
  "source": "wechat",
  "direction": "expense",
  "amount": 38.50,
  "currency": "CNY",
  "transactionAt": "2026-06-08T12:30:00+08:00",
  "description": "美团外卖-小龙虾",
  "counterparty": "北京三快科技有限公司",
  "paymentMethod": "零钱",
  "referenceNo": "wx202606081230abc123",
  "status": "completed",
  "sourceFile": "微信支付账单(202406).csv"
}
```
