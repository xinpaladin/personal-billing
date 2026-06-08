# 交付分期与验收

**版本**：2.0
**变更**：更新为 Flutter + FastAPI 技术栈；调整为 P0-P3 四阶段
**关联**：[SRS.md](./SRS.md) · [architecture.md](./architecture.md)

---

## 总览

| 阶段 | 目标 |
|------|------|
| P0 | Flutter 脚手架 + drift DB + 微信/支付宝 Parser + 手动录入 + 基础 UI |
| P1 | 自动标签引擎 + 资产管理 + 银行 Parser（ABC/BOC/ICBC） |
| P2 | 云端服务器（auth + sync）+ 其余银行 Parser + OCR 支持 |
| P3 | 可视化视图 + 备份/恢复 + 导入历史 UI |

---

## P0 — Flutter 脚手架 + 核心解析

### 范围

**包含**

- Flutter 项目创建（iOS / Android / macOS / Windows / Linux）
- drift 数据库 schema（bills, import_records, tags, bill_tags, assets, asset_snapshots, sync_queue）
- 核心枚举与模型定义
- `BillParser` 抽象接口 + `ParserRegistry`
- **微信** CSV 解析器（支持 UTF-8 和 GBK 编码）
- **支付宝** CSV 解析器
- 手动录入表单
- `ImportRecord` 导入历史记录 + SHA256 去重
- 账单列表基础 UI（查看、筛选、搜索）
- 应用壳（Material 3 + go_router 导航）

**不包含**

- 自动标签引擎
- 资产管理
- 银行 Parser（ABC/BOC/ICBC 等）
- 云端服务
- 可视化图表

### 验收清单

- [ ] `flutter create` 五平台编译通过
- [ ] drift schema 代码生成成功
- [ ] 微信/支付宝样例 CSV 解析通过（golden test）
- [ ] 重复文件导入被 SHA256 正确拦截
- [ ] 手动录入账单可正常创建和查看

---

## P1 — 标签引擎 + 资产管理 + 银行 Parser

### 范围

**包含**

- 自动标签规则引擎（关键词匹配）
- 预设系统标签 + 用户自定义标签
- 标签 CRUD UI + 规则管理
- Asset CRUD + AssetSnapshot 余额记录
- 农业银行（ABC）CSV/Excel Parser
- 中国银行（BOC）CSV/Excel Parser
- 工商银行（ICBC）CSV/Excel Parser
- 银行 Parser golden tests

**不包含**

- 云端服务器
- 其他银行 Parser
- 可视化图表

### 验收清单

- [ ] 导入账单后自动匹配标签
- [ ] 用户可自定义标签和规则
- [ ] 资产余额可录入和查看历史
- [ ] 三家银行 Parser 解析通过（golden test）

---

## P2 — 云端认证 + 同步 + 扩展解析

### 范围

**包含**

- FastAPI 服务端项目搭建
- 用户注册/登录（邮箱 + 密码 + JWT）
- 设备注册与管理
- POST `/sync/push` + GET `/sync/pull` 端点
- 客户端 sync_client（dio + 重试 + 冲突解决）
- 交通银行（BoCom）Parser
- 中信银行（CITIC）Parser
- 平安银行 Parser
- 银联云闪付 Parser
- OCR 截图导入（客户端上传 → 服务端处理）

**不包含**

- 高级可视化
- 增量同步 op log

### 验收清单

- [ ] 服务端注册/登录 API 可用
- [ ] 桌面端同步后，移动端登录可拉取相同数据
- [ ] JWT refresh 正常
- [ ] 6 个 SourceProvider 均有 parser + golden test
- [ ] OCR 导入可识别基本交易信息

---

## P3 — 可视化视图 + 备份

### 范围

- 资产分布视图（饼图 / 柱状图）
- 资产变化视图（折线图）
- 收入分析（按标签饼图 + 按月柱状图）
- 支出分析（按标签饼图 + 按月柱状图）
- 批量导入历史 UI（列表 + 详情 + 撤销 + 重新解析）
- 本地备份（JSON 导出/导入）
- 服务器端备份管理

### 验收清单

- [ ] 4 个可视化视图可用
- [ ] 图表支持日期范围和标签筛选
- [ ] 导入历史可查看、撤销、重新解析
- [ ] JSON 备份 → 恢复数据一致

---

## 功能 ↔ 阶段矩阵

| 功能 | P0 | P1 | P2 | P3 |
|------|:--:|:--:|:--:|:--:|
| Flutter 脚手架 | ✓ | | | |
| drift 数据库 | ✓ | | | |
| 微信/支付宝 Parser | ✓ | | | |
| 手动录入 | ✓ | | | |
| 导入历史记录 | ✓ | | | |
| 基础 UI | ✓ | | | |
| 自动标签引擎 | | ✓ | | |
| 资产管理 | | ✓ | | |
| ABC/BOC/ICBC Parser | | ✓ | | |
| 云端认证 | | | ✓ | |
| 多端同步 | | | | ✓ |
| 其余银行 Parser | | | ✓ | |
| OCR 支持 | | | ✓ | |
| 可视化视图 | | | | ✓ |
| 备份/恢复 | | | | ✓ |

---

## 风险与缓解

| 阶段 | 风险 | 缓解 |
|------|------|------|
| P0 | 微信 CSV 编码不一致（GBK/UTF-8） | 自动检测 BOM + 编码回退 |
| P0 | 支付宝 CSV 列名变化 | 模糊匹配列名 |
| P1 | 银行 CSV 格式差异大 | 多样本 golden test；松散列映射 |
| P2 | 同步冲突 | last-write-wins；用户手动选择 |
| P2 | OCR 准确率低 | 仅作兜底；优先文件导入 |
| P3 | 图表大数据量卡顿 | fl_chart 懒加载；按月预聚合 |
