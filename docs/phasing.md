# 交付分期与验收

**版本**：1.1  
**变更**：移除 Web；桌面 + App + 云端认证/同步  
**关联**：[SRS.md](./SRS.md) · [architecture.md](./architecture.md)

---

## 总览

| 阶段 | 目标 | 预计周期（参考） |
|------|------|------------------|
| Phase 1 | 桌面 MVP + 云端认证/基础同步 | 5–7 周 |
| Phase 2 | 移动 App + 全渠道 Parser + 智能合并 | 6–8 周 |
| Phase 3 | 增量同步 + ImportProvider + 高级分析 | 4–6 周 |

---

## Phase 1 — 桌面 MVP + 云端基础

### 范围

**包含**

- Monorepo：`pnpm` + Turborepo + `@personal-billing/core` + `@personal-billing/db`
- **Tauri 桌面应用**（Windows / macOS 优先）
- **云端服务**：注册/登录/JWT、设备注册、加密 blob 上传/下载
- `@personal-billing/sync` + `@personal-billing/api-client`
- 统一 Transaction 模型 + 客户端 SQLite + migrations
- Parser：**微信**、**支付宝**
- 文件导入 → 预览 → 确认 → 批次记录
- 同源简单去重、标签 CRUD + 规则打标
- 账户 CRUD + 手动交易
- 基础报表：收支汇总、标签占比
- 本地加密备份/恢复
- 导入后 **自动推送 sync blob**；启动时 **拉取合并**

**不包含**

- 移动 App
- 跨渠道智能合并 UI
- 6 家银行 + 云闪付 Parser
- 资产模块
- 增量同步 op log

### MVP 验收清单

- [ ] 用户可注册、登录桌面端
- [ ] 导入微信/支付宝样例，≥95% 行解析成功
- [ ] 重复导入同一文件不重复入库
- [ ] 本地编辑后 sync blob 上传成功
- [ ] 第二台桌面登录同账号，拉取后数据一致
- [ ] 服务端数据库无明文 Transaction
- [ ] 离线可查看已同步交易；联网后自动同步
- [ ] 本地备份 → 恢复数据一致
- [ ] 万条交易报表 < 3s

### 交付物

- 可安装桌面应用（至少一个平台）
- 可部署云端 Docker 镜像
- 2 个 Parser + golden tests

---

## Phase 2 — App + 多源 + 智能合并

### 范围

**包含**

- **Expo 移动 App**（共享 core/sync）
- Parser：农行、中行、工行、交行、中信、平安、银联云闪付
- 跨渠道 MergeRuleEngine + 手动合并 UI
- 资产（Asset）+ 资产分布/变化视图
- 设备管理（列表、踢出）
- 忘记密码流程
- 冲突解决 UI

**不包含**

- ImportProvider
- 同比/环比
- 增量 op log（仍可用快照同步）

### 验收清单

- [ ] App 登录后与桌面数据一致
- [ ] 9 个 SourceProvider 均有 Parser + golden test
- [ ] 跨渠道合并候选可手动确认
- [ ] 可踢出设备并阻止其继续同步
- [ ] 资产视图在桌面/App 均可用

---

## Phase 3 — 扩展与优化

### 范围

- 增量同步（op log +  periodic snapshot）
- ImportProvider 插件接口
- 高级分析：同比/环比、预算
- 手动改标 → 规则建议
- Linux 桌面打包完善

### 验收清单

- [ ] 大库同步仅传输增量，耗时显著低于全量快照
- [ ] ImportProvider 示例插件可运行
- [ ] 冲突增量合并稳定

---

## 功能 ↔ 阶段矩阵

| 功能 | P1 | P2 | P3 |
|------|:--:|:--:|:--:|
| 桌面应用 | ✓ | | |
| 移动 App | | ✓ | |
| 云端认证 | ✓ | | |
| 云端同步（快照） | ✓ | | |
| 微信/支付宝 Parser | ✓ | | |
| 银行/云闪付 Parser | | ✓ | |
| 跨渠道合并 | | ✓ | |
| 资产视图 | | ✓ | |
| 设备管理 | | ✓ | |
| 本地备份 | ✓ | | |
| 增量同步 | | | ✓ |
| ImportProvider | | | ✓ |

---

## 风险与缓解

| 阶段 | 风险 | 缓解 |
|------|------|------|
| P1 | E2E 密钥丢失无法解密 | 强制设置恢复短语；导出备份 |
| P1 | 全量快照同步慢 | Phase 3 改增量；P1 限制单库体积告警 |
| P2 | App 与桌面 UI  duplicated | 共享 core；设计系统 tokens |
| P2 | 银行 PDF 难解析 | 优先 CSV/Excel |

---

## 下一步（Phase 1 启动）

1. 初始化 monorepo 与 `@personal-billing/core`
2. 搭建 `apps/server` 认证 + sync API
3. 实现 Tauri 桌面壳 + 登录页
4. 客户端 schema migration `001_init.sql`
5. 微信/支付宝 Parser + 导入流程 + sync 闭环
