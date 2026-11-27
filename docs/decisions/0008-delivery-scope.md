# ADR-008：当前交付范围（2026-06）

状态：有效。

| 项 | 决策 |
|----|------|
| 验收平台 | **Linux 桌面**为主；移动端架构保留，非当前验收 |
| 服务端部署 | **仅本地 `docker compose`**；不上云 |
| 质量门禁 | **pre-commit**（格式化 + pre-push `scripts/verify.sh`）；不用 GitHub Actions |
| Python 环境 | `server/.venv`（非仓库根目录） |
| OCR | **Deferred** |

**理由**：个人项目先打通 Linux 桌面完整闭环；降低运维与 CI 成本；OCR 无明确用户场景。
