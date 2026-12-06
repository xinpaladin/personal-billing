# 目标架构

状态：有效。

当前目标是桌面 + App、本地优先。当前不做账号，不做云端；云端建设延后。

技术选型沿用 [0002-tech-stack.md](../decisions/0002-tech-stack.md)，这里不另写一套。产品范围见 [overview.md](../product/overview.md) 与 [0012-current-product-scope.md](../decisions/0012-current-product-scope.md)。

下面是已经确认的当前版本主路径。它还没有落到代码里。`architecture/current.md` 仍以仓库现状为准。

## 主路径

底部导航四项，启动进入概览。

| 入口 | 路径 | 负责 |
|------|------|------|
| 概览 | `/dashboard` | 现有收支概览 |
| 账单 | `/bills` | 查看和修改已有账单，处理疑似重复 |
| 导入 | `/imports` | 选定来源、选择文件、查看导入历史 |
| 设置 | `/settings` | 分类、导出备份、恢复备份 |

账单不提供手动新增。导入文件的入口只在导入页。分类管理在设置里，路径是 `/settings/tags`。

导入批次详情是 `/imports/:id`。修改已有账单是 `/bills/edit`。疑似重复是 `/bills/merge`。新建标签是 `/settings/tags/new`，标签规则是 `/settings/tags/rule`。

账单列表为空时，提示去导入页。导入失败仍用现有的失败提示。

## 留在仓库、不进入当前路由

这些能力的页面文件、本地表和 FastAPI 保留，当前路由不注册：

- 资产：`/assets`
- 手动新增账单：`/bills/new`
- 登录：`/settings/login`
- 同步设置：`/settings/sync`
- 原来的标签壳路由：`/tags`

本地表保持现状，包括 `assets` 和 `sync_queue`。服务端仍提供现有的认证与同步接口。

## 这次主路径调整不改变的行为

选文件后仍直接写入正式账单。统计口径、金额类型和数据库版本保持现状。
