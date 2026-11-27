# 文档管理规范

状态：有效。记录日期：2026-11-26。

本文规定文档放在哪里、冲突时听谁的、每次读什么、改完更新什么。产品细节、技术选型和业务模块的内容不在这里展开。

## 目录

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

## 每类文档管什么

- `GLOSSARY.md`：文档、提交说明和 AI 只用这里的现行术语。每一行是术语、本仓库里的代码或路径、业务含义。代码列以本仓库源码为准。代码里还没有的名字，代码列留空。代码改名后先改代码，再改术语表。
- `AGENTS.md`：遵守本规范，不是第二份手册。只允许四项：项目是什么、文档地图、冲突顺序、改完要核对的范围。地图和冲突顺序与本文同一表述。规范条文、术语解释、模块职责和实现细节不写进去。文档地图或冲突顺序变更时，同一次修改必须改 `AGENTS.md`。
- `product/overview.md`：产品说明。要做什么、明确不做的事、怎样算做完，以这篇为准。
- `product/modules/<模块>/overview.md`：负责什么、不负责什么、业务流程、对外能力、数据归属、允许和禁止的依赖、关键规则、实现状态、相关链接。模块尚未划分时，不预建子目录。
- `architecture/current.md`：仓库里已经存在的工程、目录和命令。没有代码时写未实现。代码落地后只改这一篇来记录目录和命令。
- `architecture/target.md`：已确认的目标结构。不表示已经做到。尚未确认时保持未填写。
- `architecture/tech-stack.md`：依赖清单。规范里不另写一份版本表。尚未选型时保持未填写。
- `standards/documentation.md`、`testing.md`、`workflow.md`：全仓库都要遵守。
- `decisions/`：背景、选项、决定、理由、影响。不把规范条文再抄一遍。改变决定时新写一条，标明取代哪一条，不改旧文。
- `roadmap/`：阶段和完成状态。不把功能清单再抄一份。
- `research/`：对比和实验。结论写进架构或决策之后才有效。

目录出现在仓库之后，写入 `architecture/current.md`，并填术语表的代码列。代码还没有时，代码列留空。

## 冲突时听谁的

1. 已经实现的行为，以代码和测试为准。文档落后就改 `architecture/current.md` 和对应模块的实现状态。
2. 应该做到的行为，以 `product/overview.md` 为准。代码做到了但违反产品说明，指出冲突，不把代码当成业务上正确。
3. 写法以 `standards/` 为准。现有代码不规范，不能当成可以照抄的理由。
4. `architecture/target.md` 和 `roadmap/` 不代表已经实现。决策只解释为什么。
5. 用词以 `GLOSSARY.md` 为准。术语表里的代码名、路径以本仓库代码为准。两边不一致时改术语表。
6. 规则、决策和代码互相矛盾，且分不清该改哪一边时，停下来说明冲突。

## 每次读什么

每次任务都读根目录 `AGENTS.md`。用到业务词时再读 `docs/GLOSSARY.md`。

按任务再打开：

- 看要做什么：`product/overview.md`。改某个已划分的模块时，再读 `product/modules/<模块>/overview.md`。
- 看现在有没有这块能力：`architecture/current.md`。
- 改目标结构：`architecture/target.md`。若推翻已接受的决定，新写一条决策。
- 改写法：只打开那一篇规范。

不预先读 `research/` 和其他模块的长文。

## 状态

开篇用一句话写状态，不要求 YAML。

- 规范、决策、目标架构：草案、有效、废弃。废弃的决策保留原文。
- 模块和 `architecture/current.md`：未实现、部分实现、已实现、待核验。

## 更新

改完代码后，只改这次影响到的那一篇正文。新代码里的名字和术语表不一致时，同时改术语表。文档地图或冲突顺序有变时，同时改 `AGENTS.md`。不影响行为、接口、数据、模块职责、架构划分、用词或规范的缺陷修复，不改文档。说不清做到哪一步，标成待核验。

不建立和产品说明重复的第二份需求、每个接口一篇说明、每张表一篇说明、对话记录，以及和 Git 重复的修改记录。
