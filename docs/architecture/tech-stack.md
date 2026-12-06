# 依赖清单

状态：有效。

下列是仓库里已经声明的依赖，也是当前技术栈。版本以 `app/pubspec.yaml`、`server/requirements.txt`、`server/requirements-dev.txt` 为准。选型理由见 [0002-tech-stack.md](../decisions/0002-tech-stack.md)。

## 客户端 `app/pubspec.yaml`

Dart SDK `>=3.2.0 <4.0.0`。

| 依赖 | 约束 |
|------|------|
| flutter / flutter_localizations | SDK |
| intl | ^0.20.2 |
| riverpod | ^3.2.1 |
| flutter_riverpod | ^3.3.1 |
| drift | ^2.16.0 |
| uuid | ^4.5.1 |
| crypto | ^3.0.6 |
| sqlite3_flutter_libs | ^0.6.0+eol |
| path_provider | ^2.1.0 |
| path | ^1.9.0 |
| pdfrx | ^2.4.5 |
| go_router | ^17.3.0 |
| freezed_annotation | ^3.1.0 |
| json_annotation | ^4.8.0 |
| csv | ^8.0.0 |
| excel | ^4.0.0 |
| dio | ^5.4.0 |
| fl_chart | ^1.2.0 |
| shared_preferences | ^2.2.0 |
| file_picker | ^12.0.0-beta.5 |
| flutter_secure_storage | ^10.3.1 |
| local_auth | ^3.0.1 |
| material_design_icons_flutter | ^7.0.0 |
| gbk_codec | ^0.4.0 |
| cryptography | ^2.9.0 |
| flutter_test | SDK |
| flutter_lints | ^6.0.0 |
| build_runner | ^2.4.0 |
| drift_dev | ^2.16.0 |
| freezed | ^3.2.5 |
| json_serializable | ^6.7.0 |
| mocktail | ^1.0.0 |

## 服务端 `server/requirements.txt`

安装位置是 `server/.venv`。

| 依赖 | 约束 |
|------|------|
| fastapi | 0.115.* |
| uvicorn[standard] | 0.34.* |
| sqlalchemy | 2.0.* |
| asyncpg | 0.30.* |
| alembic | 1.14.* |
| pydantic[email] | 2.10.* |
| pydantic-settings | 2.7.* |
| python-jose[cryptography] | 3.3.* |
| passlib[bcrypt] | 1.7.* |
| python-multipart | 0.0.* |
| httpx | 0.28.* |
| pytest | 8.3.* |
| pytest-asyncio | 0.25.* |
| loguru | 0.7.* |
| aiosqlite | 0.20.* |

`server/requirements-dev.txt`：pre-commit >=4.0、ruff >=0.9.0。

本地数据库镜像见 `docker-compose.yml`：`postgres:16-alpine`。
