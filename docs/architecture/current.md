# 现行架构

状态：部分实现。

本文只记录仓库里已经存在的工程、目录和命令。技术栈见 [0002-tech-stack.md](../decisions/0002-tech-stack.md) 与 [tech-stack.md](./tech-stack.md)。产品需求见 [overview.md](../product/overview.md)。`server/` 里的 FastAPI 认证与同步已经实现，属于当前产品延后的云端能力，见 [0012-current-product-scope.md](../decisions/0012-current-product-scope.md)。

## 与产品说明不一致

技术栈以原仓库决定为准，不把客户端框架、语言或服务端去留算进下表。下表是其余已经实现、但和产品说明或仍有效的决策不一致的地方。

| 说明 | 仓库里的代码 |
|------|----------------|
| 产品说明要求金额用精确表示 | `Bills.amount` 是 drift `real`，`UnifiedBill.amount` 是 `double` |
| 选择文件后先预览，确认才写入正式交易 | `importBillProvider` 解析后逐条 `insert`，没有预览确认 |
| 导入异常不应留下不完整的正式交易 | 插入不在一个事务里；失败时批次改为 `partialFail`，已插入的账单仍在 |
| 首批要解析 CSV 和常见 Excel | 选择器允许 csv 和 pdf；没有 Excel 解析 |
| 无效交易不参与统计；退款不应当成普通收入 | 概览只排除 `transfer`，不看 `BillStatus`；退款关键词打成收入标签 |
| 分析要有上月、去年、自定义范围，并能进入明细 | `DashboardRange` 只有 `thisMonth`、`last3Months`、`thisYear`；概览不跳到账单 |
| ADR-005 写解析器 ID `unionpay_quickpass` | 枚举是 `BillSource.unionpay` |

表结构、字段和接口以代码为准：`app/lib/data/database/database.dart`、`server/app/models/`、`server/app/api/`。

## 目录

```text
personal-billing/
├── app/                          # Flutter 客户端
│   ├── lib/
│   │   ├── main.dart
│   │   ├── app.dart              # MaterialApp、主题、go_router
│   │   ├── app_bootstrap.dart
│   │   ├── core/                 # 枚举、异常、服务地址
│   │   ├── data/                 # drift、仓库、同步与备份服务
│   │   ├── domain/               # parser、tagger、merge、sync、pdf
│   │   ├── features/             # dashboard bills assets tags imports settings auth
│   │   └── shared/
│   ├── test/                     # flutter_test；样例在 test/fixtures/
│   └── pubspec.yaml
├── server/                       # FastAPI
│   ├── app/
│   │   ├── api/                  # auth、sync、devices
│   │   ├── models/               # SQLAlchemy
│   │   ├── schemas/              # Pydantic
│   │   ├── services/
│   │   ├── crud/
│   │   └── core/
│   ├── tests/
│   ├── requirements.txt
│   ├── requirements-dev.txt
│   └── .venv/                    # 本地虚拟环境，不入库
├── scripts/                      # setup-dev.sh、verify.sh、venv.sh、ruff-format.sh
├── docker-compose.yml            # 本地 Postgres 16 + API
└── docs/
```

当前底部导航是概览 `/dashboard`、账单 `/bills`、导入 `/imports`、设置 `/settings`。启动进入 `/dashboard`。分类在 `/settings/tags`。当前路由不注册 `/assets`、`/bills/new`、`/settings/login`、`/settings/sync`、`/tags`。这些页面对应的文件仍在 `app/lib/features/`。

客户端本地表：`bills`、`import_records`、`tags`、`bill_tags`、`assets`、`asset_snapshots`、`sync_queue`。`AppDatabase.schemaVersion` 为 1。

PDF 密码不在这些表里。它由 PdfPasswordStore 放在 flutter_secure_storage，键前缀是 pdf-open:。导入入口接受 pdf。默认 PdfParserRegistry 为空，选中的来源没有解析器时提示「该来源暂不能解析 PDF」。

服务端表：`users`（含 `sync_key_salt`）、`devices`、`refresh_tokens`、`sync_records`。

已有 HTTP 路径：

| 方法 | 路径 |
|------|------|
| GET | `/health` |
| POST | `/auth/register`、`/auth/login`、`/auth/refresh`、`/auth/logout` |
| GET、PUT | `/auth/sync-salt` |
| GET | `/devices` |
| DELETE | `/devices/{device_id}` |
| POST | `/sync/push` |
| GET | `/sync/pull` |

同步线上前缀是 `enc:v1:`。本地 `sync_queue.payload` 是明文 JSON。服务端按字符串保存 payload。

## 命令

```bash
./scripts/setup-dev.sh

cd app && flutter pub get
cd app && dart run build_runner build
cd app && flutter test && flutter analyze lib

export LIBGL_ALWAYS_SOFTWARE=1 MESA_LOADER_DRIVER_OVERRIDE=llvmpipe
cd app && flutter run -d linux

docker compose up -d --build
curl http://127.0.0.1:8000/health

source server/.venv/bin/activate
cd server && pytest -q

./scripts/verify.sh
pre-commit run --all-files
pre-commit run --hook-stage pre-push --all-files
```

Linux 上 `flutter_secure_storage` 需要系统包 `libsecret-1-dev`。客户端默认 API 地址是 `http://127.0.0.1:8000`（`app/lib/core/server_config.dart`）。主题字体族是 `LXGWNeoXiHeiPlus`。
