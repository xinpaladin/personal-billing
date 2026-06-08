# 变更日志

## 2026-06-08 — P0 Code Review 修复 (`c7e058f`)

### 客户端

| Bug | 严重度 | 描述 | 修复 |
|-----|--------|------|------|
| Row-level parse abort | Critical | 单行 CSV 解析错误导致整批导入被丢弃 | `ParseResult` 累积错误，不中断 |
| `status` 字段静默丢失 | Critical | `BillsCompanion` 缺少 `status`，pending 变为 completed | 所有 insert 路径添加 `status` |
| 转账被分类为支出 | High | `BillDirection.transfer` 永远不产生 | WeChat/Alipay parser 添加转账检测 |
| 日期回退到 `now()` | High | 无法解析的日期静默变为当前时间 | `throw FormatException` |
| CRLF CSV 行尾 | Medium | `eol: '\n'` 硬编码，Windows CSV 每行带 `\r` | 自动检测行尾 |
| `latin1` 编码回退 | Medium | 非 UTF-8/GBK 文件静默产生乱码 | `throw ParseException` |
| `update()` 字段不全 | Medium | `bill_repository.update` 只写 4/17 字段 | 完整字段支持 |
| nullable 字段无法清空 | Medium | `asset_repository.update` 无法将字段设为 null | `clearInstitution`/`clearNotes` 参数 |
| `recordSnapshot` 余额不同步 | Medium | 快照插入后 `Assets.balance` 不更新 | 事务中同步更新 |
| `rollback()` 非原子 | Medium | 账单删除成功但状态更新可能失败 | `_db.transaction()` |
| `amount` 为 `double` | High | IEEE 754 浮点精度风险 | 推迟至 P1，迁移到 `int` 分 |

### 服务端

| Bug | 严重度 | 描述 | 修复 |
|-----|--------|------|------|
| Bcrypt logout | Critical | `hash_password`（bcrypt）用作 token 查询，每次 salt 不同 | `hash_token()` 使用 SHA256 |
| `sync/push` NULL | Critical | `user_id=None` 分配给 NOT NULL 列 | `get_current_user` 依赖 |
| 端点无认证 | Critical | `user_id: "TODO"` 硬编码 | `get_current_user` + `HTTPBearer` |
| `expires_at` 类型不匹配 | High | JWT `exp`（int Unix ts）赋值 DateTime 列 | `datetime.fromtimestamp` |
| Refresh token 轮换不完整 | High | `/refresh` 不验证旧 token，不存储新 token | 验证 → 删除 → 存储 |
| 用户枚举 | Medium | 注册返回 "Email already registered" | 通用 "Registration failed" |

## 2026-06-08 — 文档重构

- 移除 `docs/superpowers/specs/2026-06-08-personal-billing-design.md`（内容已分散到各独立文档）
- 新增 `docs/README.md`（导航索引）
- 新增 `docs/changelog.md`（本文件）
- 更新 `CLAUDE.md` 文档索引
