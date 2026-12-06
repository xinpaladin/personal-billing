# 测试

状态：有效。

- 客户端在 `app/` 用 `flutter test`，静态检查用 `flutter analyze lib`。
- 服务端在 `server/.venv` 里用 `pytest`。
- 推送前的全量检查是 `./scripts/verify.sh`，与 pre-push 钩子相同：`flutter pub get`、`flutter analyze lib`、`flutter test`、`pytest -q`。
- 每个解析器有对应用例，用例通过解析注册表并传入账单来源。样例在 `app/test/fixtures/`，使用合成数据，不放入真实个人账单。
- 新增解析器时先写对应用例。
