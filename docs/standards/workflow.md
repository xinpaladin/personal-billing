# 工作流

状态：有效。

- Python 工具和依赖装在 `server/.venv`。首次执行 `./scripts/setup-dev.sh`。
- 提交时 pre-commit 格式化 `server/` 下的 Python（ruff）和 `app/` 下的 Dart。
- 推送时 pre-push 执行 `./scripts/verify.sh`。
- 本地服务端只用仓库根目录的 `docker compose` 起 Postgres 和 API。
- 改 drift 表结构时递增 `AppDatabase.schemaVersion` 并写迁移。
- 改同步协议时同时改 `docs/architecture/current.md` 和 `server/tests/test_sync.py`。
- 改服务端接口时同时改对应的 Pydantic schema。
