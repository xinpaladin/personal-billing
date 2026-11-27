# ADR-009：同步 E2E 加密（2026-06）

状态：废弃。被 [0012-current-product-scope.md](./0012-current-product-scope.md) 取代。当前产品不做账号和云端。

| 项 | 决策 |
|----|------|
| 算法 | PBKDF2-HMAC-SHA256（100k）→ AES-256-GCM |
| 盐 | 每用户随机 16 字节；`users.sync_key_salt`（base64）；`GET/PUT /auth/sync-salt` |
| 口令 | **同步密码**（注册/登录时设置；设置页可重新解锁） |
| 本地队列 | `sync_queue.payload` 保持明文（仅本地 SQLite） |
| 线上传输 | push 前加密；pull 后解密 |
| 迁移 | 无 `enc:v1:` 前缀的 payload 按明文 JSON 处理 |

**理由**：满足 NFR-01 / FR-09.5；服务端仅见密文与元数据，无法还原财务内容。
