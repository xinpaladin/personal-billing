# ADR-011：技术栈维持原仓库决定

状态：有效。记录日期：2026-11-27。

## 背景

[0010-align-product-requirements.md](./0010-align-product-requirements.md) 在对齐产品说明时，把运行形态、技术栈、认证与同步、交付范围和加密标为废弃，并把目标结构写成 Android / iOS 与 TypeScript。

## 决定

技术栈和工程决定恢复为原仓库决定。本决定取代 0010 对下列文件的取代关系：

- [0001-runtime.md](./0001-runtime.md)
- [0002-tech-stack.md](./0002-tech-stack.md)
- [0004-auth-sync.md](./0004-auth-sync.md)
- [0006-auth-strategy.md](./0006-auth-strategy.md)
- [0008-delivery-scope.md](./0008-delivery-scope.md)
- [0009-e2e-encryption.md](./0009-e2e-encryption.md)

上述决定恢复为有效。依赖清单仍是 `architecture/tech-stack.md`。

产品要做什么、明确不做的事、怎样算做完，只以 `product/overview.md` 为准。产品说明不替换技术栈，目标架构不另写一套技术选型。

## 理由

产品说明是需求设计。仓库已经选定的技术栈继续使用。

## 影响

- 0010 废弃。
- `architecture/target.md` 不再规定新的客户端框架、语言或服务端去留。
