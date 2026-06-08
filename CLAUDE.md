# CLAUDE.md — personal-billing 项目指南

个人财务管理系统。目标用户为中国个人。**桌面 + App 双端**，**云端认证与多端同步**，**无 Web 端**。

## 文档索引

| 文档 | 用途 |
|------|------|
| [README.md](./README.md) | 产品背景与功能概览 |
| [docs/SRS.md](./docs/SRS.md) | 软件需求规格 |
| [docs/architecture.md](./docs/architecture.md) | 系统架构 |
| [docs/data-model.md](./docs/data-model.md) | 数据模型（客户端 + 服务端） |
| [docs/phasing.md](./docs/phasing.md) | 分期交付与验收 |
| [docs/decisions.md](./docs/decisions.md) | 技术决策（ADR） |
| [docs/superpowers/specs/2026-06-08-personal-billing-design.md](./docs/superpowers/specs/2026-06-08-personal-billing-design.md) | 完整系统设计 |

## 技术栈（已定）

- **框架**：Flutter 3.x (Dart 3) — 单代码库覆盖 iOS / Android / macOS / Windows / Linux
- **状态管理**：Riverpod 2
- **路由**：go_router
- **本地数据库**：drift (SQLite ORM) — 类型安全、响应式、自动迁移
- **图表**：fl_chart
- **CSV/Excel**：csv + excel 包
- **HTTP 客户端**：dio
- **服务端**：Python FastAPI + PostgreSQL + SQLAlchemy
- **认证**：JWT access + refresh token
- **测试**：flutter_test + mocktail（客户端），pytest（服务端）

## 仓库结构

```
personal-billing/
├── app/                         # Flutter 应用（全部平台）
│   ├── lib/
│   │   ├── main.dart            #   入口
│   │   ├── app.dart             #   MaterialApp, 主题, 路由
│   │   ├── core/                #   常量、异常、扩展
│   │   ├── data/                #   drift 表、模型、仓库
│   │   ├── domain/              #   parser/, tagger/, sync/
│   │   ├── features/            #   dashboard, bills, assets, tags, settings, auth
│   │   └── shared/              #   共享组件
│   ├── test/
│   ├── ios/ android/ macos/ windows/ linux/
│   └── pubspec.yaml
├── server/                      # FastAPI 云端服务
│   ├── app/
│   │   ├── api/                 #   路由处理
│   │   ├── models/              #   SQLAlchemy 模型
│   │   ├── schemas/             #   Pydantic schema
│   │   ├── services/            #   业务逻辑
│   │   └── core/                #   配置、安全
│   ├── tests/
│   └── requirements.txt
└── docs/                        # 文档与设计规格
```

## 核心约定

### Domain

- Parser 实现 `BillParser` 接口，通过 `ParserRegistry` 注册
- 金额用 `double` 存储（drift RealColumn），正数绝对值；`BillDirection` 区分收支
- 时间 ISO 8601 存储；展示 `yyyy-MM-dd HH:mm`
- Parser 输出 `UnifiedBill`，直接入库

### 云端与隐私

- 服务端 **只存** 账号、设备、sync 记录元数据
- 财务明文 **不得** 上传未加密
- 主密码仅客户端持有，用于派生 E2E 密钥

### Parser

- 每个来源一个 Parser 类，实现 `BillParser` 接口
- 必须 golden file 测试；禁止真实 PII fixture
- CSV 解析支持 UTF-8 和 GBK 编码自动检测

### SourceProvider ID

`wechat` | `alipay` | `unionpay_quickpass` | `abc` | `boc` | `icbc` | `bocom` | `citic` | `pingan` | `manual`

## 开发顺序

1. P0：Flutter 脚手架 + drift DB + 微信/支付宝 Parser + 手动录入 + 基础 UI
2. P1：自动标签引擎 + 资产管理 + 银行 Parser（ABC/BOC/ICBC）
3. P2：云端服务器（auth + sync）+ 其余银行 Parser + OCR 支持
4. P3：可视化视图 + 备份/恢复 + 导入历史 UI

详见 [docs/phasing.md](./docs/phasing.md)。

## 常用命令

```bash
cd app

# 安装依赖
flutter pub get

# 代码生成（drift、freezed）
dart run build_runner build

# 运行桌面端
flutter run -d linux      # 或 macos, windows

# 运行移动端
flutter run -d android     # 或 ios

# 测试
flutter test
flutter test --coverage

# 服务端
cd server
pip install -r requirements.txt
uvicorn app.main:app --reload
```

## 修改代码时

- 新 Parser → golden test 先行
- 改 drift schema → 递增 schemaVersion + migration
- 改 sync 协议 → 更新 architecture.md + 集成测试
- 改 server API → 更新 Pydantic schema
