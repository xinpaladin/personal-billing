# ADR-004：云端认证与同步

状态：废弃。被 [0012-current-product-scope.md](./0012-current-product-scope.md) 取代。当前产品不做账号和云端。

| 项 | 决策 |
|----|------|
| 认证 | 邮箱 + 密码注册/登录；JWT access + refresh token |
| 多设备 | 每设备注册 deviceId；登录态与设备绑定，可远程撤销 |
| 同步模型 | 本地 SQLite 为主副本；sync_queue → push/pull |
| 加密 | 端到端：财务明文不出客户端；**AES-256-GCM** + **PBKDF2**（100k，`sync_key_salt`） |
| 同步密码 | 独立于账号密码；会话内派生密钥；多设备须相同口令 |
| payload 格式 | wire 前缀 `enc:v1:`；服务端 `sync_records.payload` 存密文；pull 兼容历史明文 |
| 冲突 | last-write-wins（updatedAt）；复杂冲突用户选择 |
| 服务端可见 | 账号元数据、设备列表、sync 记录；不可见财务明文 |
