# AGENTS.md

personal-billing 是个人账单整理与消费分析工具。

## 文档地图

```text
AGENTS.md
README.md
docs/
  README.md
  GLOSSARY.md
  product/
    overview.md
    modules/README.md
  architecture/
    current.md
    target.md
    tech-stack.md
  standards/
    documentation.md
    testing.md
    workflow.md
  decisions/
  roadmap/
  research/
```

`docs/research/` 不是现行事实。只有当前任务点名的那一篇才读。

## 冲突顺序

1. 已经实现的行为，以代码和测试为准。文档落后就改 `architecture/current.md` 和对应模块的实现状态。
2. 应该做到的行为，以 `product/overview.md` 为准。代码做到了但违反产品说明，指出冲突，不把代码当成业务上正确。
3. 写法以 `standards/` 为准。现有代码不规范，不能当成可以照抄的理由。
4. `architecture/target.md` 和 `roadmap/` 不代表已经实现。决策只解释为什么。
5. 用词以 `GLOSSARY.md` 为准。术语表里的代码名、路径以本仓库代码为准。两边不一致时改术语表。
6. 规则、决策和代码互相矛盾，且分不清该改哪一边时，停下来说明冲突。

## 改完要核对的范围

改完代码后，只改这次影响到的那一篇正文。新代码里的名字和术语表不一致时，同时改术语表。文档地图或冲突顺序有变时，同时改 `AGENTS.md`。不影响行为、接口、数据、模块职责、架构划分、用词或规范的缺陷修复，不改文档。说不清做到哪一步，标成待核验。
