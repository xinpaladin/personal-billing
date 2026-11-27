# ADR-012：当前产品范围

状态：有效。记录日期：2026-11-27。

## 背景

产品说明曾把当前范围写成 Android / iOS、并要求独立的 TypeScript 模块。[0001-runtime.md](./0001-runtime.md) 则把云端账号和多端同步写成当前就要做的事。二者同时有效，产品范围无法判断。

## 决定

当前产品范围：

- 功能以 `product/overview.md` 的需求设计为准：导入、统一交易、去重、分类、分析、本地备份。不做每日记账、OCR、商业化、家庭账本和 Web。
- 形态是桌面 + App，本地优先。
- 当前不做账号，不做云端。云端建设延后，不从产品中删除。

技术栈仍以 [0002-tech-stack.md](./0002-tech-stack.md) 为准。产品说明不另写技术选型。

本决定取代：

- [0001-runtime.md](./0001-runtime.md) 中「当前就要自建云端、做多端同步」的条款。该决定里的桌面 + App、不含 Web、本地优先继续有效，因此 0001 不整篇废弃。
- [0004-auth-sync.md](./0004-auth-sync.md)、[0006-auth-strategy.md](./0006-auth-strategy.md)、[0009-e2e-encryption.md](./0009-e2e-encryption.md) 把云端认证、同步和加密当作当前产品的效果。三份改为废弃，正文保留。
- [0011-keep-repo-tech-stack.md](./0011-keep-repo-tech-stack.md) 中把 0004、0006、0009 恢复为当前产品的效果。0011 里「技术栈恢复为原仓库决定」继续有效，正文不改。

[0003-import.md](./0003-import.md)、[0007-parser.md](./0007-parser.md)、[0008-delivery-scope.md](./0008-delivery-scope.md) 继续有效。0008 是当前工程验收方式（Linux 桌面、本地 Docker），不是产品范围。

## 理由

功能需求已经写在产品说明里。当前版本先完成桌面和 App 上的本地闭环。账号和云端留到以后，避免和「当前就要同步」的旧决定混在一起。

## 影响

- 应该做到的行为以 `product/overview.md` 和本决定为准。
- 仓库里已有的 FastAPI 认证与同步仍记在 `architecture/current.md`，属于已实现但当前产品延后的能力。
- 目标结构不另写技术选型。
