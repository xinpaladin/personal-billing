# Personal Billing — System Design & Requirements

## Overview

个人财务管理系统，面向中国用户。核心能力：多平台账单解析 → 统一格式 → 自动标签 → 资产管理 → 数据分析。

**Platforms**: iOS, Android, macOS, Windows, Linux (single Flutter codebase)
**Server**: FastAPI cloud for authentication and multi-device data sync
**Architecture**: Local-first, fully offline capable, cloud sync opt-in

## Technology Stack

| Layer | Choice | Scope |
|-------|--------|-------|
| Client Framework | Flutter 3.x (Dart 3) | All platforms |
| State Management | Riverpod 2 | Client |
| Local Database | drift (SQLite ORM) | Client — type-safe, reactive, migrations |
| Charts | fl_chart | Visualization views |
| HTTP Client | dio | Server API calls |
| CSV/Excel | csv + excel packages | Bill parsing |
| Server | FastAPI (Python) | Auth, sync, AI services |
| Server DB | PostgreSQL + SQLAlchemy | User accounts, sync records |
| Auth | JWT + refresh tokens | Server |
| Testing | flutter_test + mocktail | Client unit/widget/integration |

## Architecture

```
┌──────────────────────────────────────────┐
│       CLOUD SERVER (FastAPI + Python)    │
│  Auth (JWT) │ Sync Engine │ AI Services  │
│  PostgreSQL (users, sync, backup)        │
└────────────────┬─────────────────────────┘
                 │ HTTPS REST API
┌────────────────┴─────────────────────────┐
│           FLUTTER APP (Dart)             │
│  ┌────────────────────────────────────┐  │
│  │  UI Layer (Material 3)             │  │
│  │  Dashboard │ Bills │ Assets │ Tags  │  │
│  ├────────────────────────────────────┤  │
│  │  State Layer (Riverpod)            │  │
│  ├────────────────────────────────────┤  │
│  │  Business Logic (Pure Dart)        │  │
│  │  Bill Parser │ Tag Engine │ Sync   │  │
│  ├────────────────────────────────────┤  │
│  │  Data Layer (drift / SQLite)       │  │
│  └────────────────────────────────────┘  │
│  iOS · Android · macOS · Windows · Linux │
└──────────────────────────────────────────┘
```

## Data Models

### UnifiedBill

Core entity — all bills, regardless of source, normalized into this structure.

| Field | Type | Description |
|-------|------|-------------|
| id | UUID (PK) | Primary key |
| importId | UUID? (FK) | Link to ImportRecord (null for manual entries) |
| source | Enum | wechat, alipay, cloudpay, abc, boc, icbc, bocom, citic, pingan, manual |
| direction | Enum | income, expense, transfer |
| amount | Decimal | Positive value in RMB (元), Decimal avoids float precision issues |
| currency | String | Default "CNY" |
| transactionAt | DateTime | 交易时间 |
| bookedAt | DateTime? | 入账时间 (when different, e.g. credit card settlement delay) |
| description | String | 交易描述/摘要 — primary auto-tag matching source |
| counterparty | String? | 对方账户/商户名 — key field for merge matching |
| category | String? | 银行原始分类 (bank's own category, kept as reference) |
| paymentMethod | String? | 支付方式 (零钱/银行卡/花呗) |
| referenceNo | String? | 交易单号/流水号 — most reliable dedup identifier |
| status | Enum | pending, completed, failed |
| rawData | JSON? | Original CSV row preserved as JSON for audit |
| sourceFile | String? | Source filename (denormalized convenience field) |
| tags | List\<Tag\> | Many-to-many relationship |
| notes | String? | User notes |
| createdAt | DateTime | |
| updatedAt | DateTime | |

### ImportRecord

Tracks each imported file for audit trail, rollback, and re-processing.

| Field | Type | Description |
|-------|------|-------------|
| id | UUID (PK) | |
| source | BillSource | Which parser was used |
| originalName | String | Original filename |
| storedPath | String | Local storage path of saved file copy |
| fileSize | int | Bytes |
| fileHash | String? | SHA256 for dedup (prevent re-import of same file) |
| rowCount | int | Total rows in file |
| importedCount | int | Rows actually imported |
| skippedCount | int | Rows skipped (duplicates) |
| status | Enum | importing, done, partial_fail, rolled_back |
| errors | JSON? | Parse error details |
| importedAt | DateTime | |
| rolledBackAt | DateTime? | |

Relationship: ImportRecord 1 ──── * UnifiedBill (via importId FK)

Operations: list history, view details, rollback (delete all bills from import), re-process (re-parse with updated parser), SHA256 dedup guard.

### Tag

| Field | Type | Description |
|-------|------|-------------|
| id | UUID (PK) | |
| name | String | e.g. "餐饮" |
| icon | String? | Emoji |
| color | String? | Hex color |
| parentId | UUID? | For hierarchical tag structure |
| isSystem | Bool | Built-in vs user-created |
| createdAt | DateTime | |

### Asset

| Field | Type | Description |
|-------|------|-------------|
| id | UUID (PK) | |
| name | String | e.g. "工行储蓄卡" |
| type | Enum | bank_account, alipay_balance, wechat_balance, investment, cash, real_estate, other |
| balance | Decimal | Current balance |
| currency | String | Default "CNY" |
| institution | String? | Bank/institution name |
| accountNo | String? | Masked account number |
| isActive | Bool | |
| notes | String? | |
| createdAt/updatedAt | DateTime | |

### AssetSnapshot

Tracks balance changes over time for charting asset change trends.

| Field | Type | Description |
|-------|------|-------------|
| id | UUID (PK) | |
| assetId | UUID (FK) | |
| balance | Decimal | |
| recordedAt | DateTime | Snapshot timestamp |
| source | Enum | manual, synced |

## Bill Parser Pipeline

```
File Selected (.csv/.xlsx/image)
  → Hash check (SHA256 — prevent re-import of same file)
  → Copy to local storage (imports/YYYY-MM/source-hash.ext)
  → INSERT ImportRecord (status=importing)
  → Format Detection (file extension + header pattern match)
  → Parser dispatch (WeChat/Alipay/Bank strategy pattern)
  → Field mapping → List<UnifiedBill>
  → Dedup check (by referenceNo + amount + transactionAt)
  → Auto-tag (keyword rules engine)
  → INSERT bills with importId FK
  → UPDATE ImportRecord (status=done, counts finalized)
  → Return summary to UI
```

### Parser Interface

```dart
abstract class BillParser {
  BillSource get source;
  bool canParse(String filePath, List<String> headers);
  Future<List<UnifiedBill>> parse(String filePath);
}
```

Adding a new bank = implementing one BillParser subclass + a field mapping table.

### Source Coverage & Priority

| Priority | Sources | Rationale |
|----------|---------|-----------|
| P0 | WeChat, Alipay, Manual entry | Covers 90%+ daily transactions. WeChat+Alipay are the dominant payment methods in China. |
| P1 | ABC, BOC, ICBC | Three of the four major state banks. CSV formats are well-structured and parser pattern is reusable. |
| P2 | BoCom, CITIC, PingAn, OCR | Lower usage frequency. OCR serves as fallback when no electronic export is available. |

## Auto-Merge & Dedup

- **Auto-merge** (high confidence): same referenceNo + same amount + timestamp diff < 1 minute → keep one (prefer more detailed source)
- **Suggest merge** (manual review): same amount + similar counterparty (>80% text match) + diff < 1 hour → show merge suggestion card in UI
- **Keep separate**: different referenceNo OR different amount OR diff > 24 hours → definitely distinct transactions

## Tag System

### Default System Tags

- **收入类**: 工资, 奖金, 投资收益, 退款, 其他收入
- **支出类**: 餐饮, 交通, 购物, 住房, 水电, 通讯, 医疗, 教育, 娱乐, 人情, 日用, 其他

### Auto-Tag Rules (keyword-based, user extensible)

- description contains "美团/饿了么/外卖" → 餐饮
- description contains "滴滴/地铁/公交" → 交通
- description contains "淘宝/京东/拼多多" → 购物
- description contains "房租/物业" → 住房
- description contains "医院/药店" → 医疗
- direction=income AND amount > 5000 → 工资

Users can add, edit, and delete both tags and rules.

## Visualization Views

1. **Asset Distribution**: Pie chart by asset type, bar chart by institution, total net worth card. Filter by type and currency.
2. **Asset Changes**: Line chart over time, month-over-month delta indicators, snapshot comparison (select 2 dates).
3. **Income Analysis**: Pie by tag, bar by month, top 5 income sources. Filter by date range and tag.
4. **Expense Analysis**: Pie by tag, bar by month, top 10 expenses. Filter by date range and tag.

## Data Sync Protocol

- **Local-first**: All CRUD writes to local SQLite first, returns immediately (user not blocked)
- **Background sync**: Queued changes pushed via `POST /sync/push` with exponential backoff retry
- **Pull on start**: `GET /sync/pull?since={last_timestamp}` to fetch changes from other devices
- **Conflict resolution**: Last-write-wins (each record has updatedAt, sufficient for single-user scenario)
- **Tombstones**: Soft delete with sync propagation (deleted records marked, not purged)

## Backup Strategy

- **Local backup**: Export SQLite → JSON (portable, full restore) or CSV (per table). Share/save to device storage.
- **Server backup**: Server keeps encrypted copy of synced data. User can request full export. Scheduled PostgreSQL dumps on server side.

## Non-Functional Requirements

| Category | Requirement |
|----------|-------------|
| Privacy | All data stored locally by default. Server sync is opt-in. Raw bill data stays on device. Server stores anonymized sync records. |
| Offline | App fully functional without network. Sync queues and retries on reconnect. |
| Performance | Parse 10,000 bills < 2 seconds. UI responsive at 100,000+ records. Charts render < 500ms. |
| Security | JWT with refresh tokens. HTTPS only. Local SQLite encrypted via sqlcipher. Password/biometric app lock. |
| i18n | Chinese (zh-CN) primary language. All UI text internationalized via Flutter intl. |
| Desktop | macOS 12+ / Windows 10+ / Linux. Native window management, system tray, auto-start. |
| Mobile | iOS 15+ / Android 8+. Adaptive layout (phone + tablet). |

## Project Structure

```
personal-billing/
├── app/                         # Flutter application
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart             # MaterialApp, theme, router
│   │   ├── core/                # Constants, exceptions, extensions
│   │   ├── data/                # drift tables, models (freezed), repositories
│   │   ├── domain/              # parser/, tagger/, sync/
│   │   ├── features/            # dashboard, bills, assets, tags, settings, auth
│   │   └── shared/              # Shared widgets
│   ├── test/
│   ├── ios/ android/ macos/ windows/ linux/
│   └── pubspec.yaml
├── server/                      # FastAPI cloud server
│   ├── app/
│   │   ├── api/                 # Route handlers
│   │   ├── models/              # SQLAlchemy models
│   │   ├── schemas/             # Pydantic schemas
│   │   ├── services/            # Business logic
│   │   └── core/                # Config, security
│   ├── tests/
│   └── requirements.txt
├── docs/
│   ├── superpowers/specs/       # Design specs
│   └── bill-formats/            # Bank bill format references
└── README.md
```

## Development Priorities

1. **P0**: Flutter app scaffold + drift database setup + WeChat parser + Alipay parser + manual bill entry + basic CRUD UI
2. **P1**: Auto-tag engine + asset management (CRUD + snapshots) + bank parsers (ABC, BOC, ICBC)
3. **P2**: Cloud server (auth + sync endpoints) + remaining bank parsers + OCR support
4. **P3**: Visualization views (all 4) + backup/restore + import history UI

## Bug Fixes

### 2026-06-08 — Code Review Fixes (commit `c7e058f`)

**Client**

| Bug | Severity | Description | Fix |
|-----|----------|-------------|-----|
| Row-level parse abort | Critical | Single malformed CSV row discarded entire import | `ParseResult` with error accumulation per row |
| `status` silently dropped | Critical | `BillsCompanion` missing `status` — pending bills became completed | Added `status` to all insert paths |
| Transfer misclassified | High | `BillDirection.transfer` never produced; transfers became expenses | Transfer keyword detection in WeChat/Alipay parsers |
| Date fallback to `now()` | High | Unparseable dates silently became current time | `throw FormatException` on invalid date |
| CRLF CSV breakage | Medium | Hardcoded `eol: '\n'` left `\r` on every Windows CSV field | Auto-detect line endings |
| `latin1` encoding fallback | Medium | Non-UTF-8/GBK files produced garbage text silently | `throw ParseException` |
| `update()` missing fields | Medium | `bill_repository.update` only wrote 4 of 17 fields | Full field support: direction, amount, transactionAt, category, paymentMethod, referenceNo, status |
| Clearing nullable fields | Medium | `asset_repository.update` could not set institution/notes to null | `clearInstitution`/`clearNotes` flags |
| `recordSnapshot` balance drift | Medium | Snapshot inserted but `Assets.balance` never updated | Transactional update of both tables |
| `rollback()` non-atomic | Medium | Bill delete could succeed while status update fails | Wrapped in `_db.transaction()` |
| `amount` as `double` | High | IEEE 754 float precision risk for financial calculations | Deferred to P1 — migrate to `int` cents |

**Server**

| Bug | Severity | Description | Fix |
|-----|----------|-------------|-----|
| Bcrypt logout broken | Critical | `hash_password` (bcrypt) used for token lookup — different salt, never matched | `hash_token()` using SHA256 |
| `sync/push` NULL crash | Critical | `user_id=None` assigned to NOT NULL column | `get_current_user` dependency |
| No auth on endpoints | Critical | `user_id: "TODO"` hardcoded on all protected routes | `get_current_user` via `HTTPBearer` |
| `expires_at` type mismatch | High | JWT `exp` (int Unix timestamp) assigned to DateTime column | `datetime.fromtimestamp(ts, tz=timezone.utc)` |
| Refresh token rotation | High | `/refresh` never verified old token or stored new one | Verify old token → delete → store new |
| User enumeration | Medium | Registration returned "Email already registered" | Generic `409 "Registration failed"` |
