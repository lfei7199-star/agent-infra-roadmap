# Git 面试题库

> 规范：问题 → 原理 → 工程 → 项目 → 追问。

---

## Q1：Git 是快照模型还是差异模型？这对分支意味着什么？

### 🟢 Level 1 · 30 秒回答

快照模型。每次 commit 保存整个项目树的状态，不是"相对上次改了哪几行"。相同内容只存一份（内容哈希寻址），未变文件在多个 commit 间共享对象。所以创建分支和回滚都很快——分支只是一个指向 commit 的指针。

### 🟡 Level 2 · 原理

Git 有四种对象：`blob`（文件内容）、`tree`（目录结构）、`commit`（指向 tree + 父节点 + 元数据）、`tag`。

```
commit → tree → blob (未变文件复用同一个 hash)
       → tree → blob (变了的文件是新 hash)
```

因为内容相同则 hash 相同，快照并不浪费空间。branch 是 `.git/refs/heads/<name>` 里的一个 40 字节 hash——写一个文件就是创建分支。

### 🟠 Level 3 · 工程实现

日常最小流程：

```bash
git status                      # 看清工作区/暂存区状态
git add <file>                  # 快照进暂存区
git commit -m "docs: ..."       # 本地 DAG 新增节点
git pull --rebase origin main   # 同步远端
git push -u origin main
```

本仓库用 commit message 前缀当可搜索的学习日志：

```bash
git log --oneline --grep="experiment:"
```

### 🔴 Level 4 · 项目实现

**正在发生。** 本仓库 `agent-infra-roadmap` 自身就是实践：骨架、Day 1 笔记、代码实验分三次 commit，前缀分别是 `docs:` / `docs:` / `feat:`。commit hash 记录在 `00-roadmap/learning-log.md`。

> 这是真实证据，不是假设。招聘方可以直接看 Git History。

### 🔥 Level 5 · 追问

| 追问 | 应答要点 |
|------|----------|
| `add` 后又改文件，commit 提交哪份？ | 暂存区那份旧快照，必须重新 add |
| `merge` vs `rebase`？ | merge 保留分叉 + merge commit；rebase 线性但改写 hash，已 push 的不能 rebase |
| push 被拒怎么办？ | `git pull --rebase origin main`，不要对共享分支强推 |
| `git status` 里 `??` / `A` / `M` / `D`？ | 未跟踪 / 新增 / 修改 / 删除 |
| commit 写错了怎么办？ | 未 push 用 `commit --amend`；已 push 用新 commit 修正 |
| 怎么找回"丢失"的 commit？ | `git reflog`，它记录所有 HEAD 移动 |

### ⚠️ 易错点

- commit message 写 "update" —— 三个月后完全无法定位
- 对已 push 的提交 rebase
- `.venv` 没进 `.gitignore`
- 在本机环境用 `git stash`（实测破坏仓库引用，见 `01-foundation/git/git.md` §7）

### 🔗 相关知识

`内容寻址存储` · `DAG` · `CI/CD` · `Agent 状态回溯`

---

## Q2：Agent Runtime 为什么要借鉴 Git 的 DAG 思想做状态管理？

### 🟢 Level 1 · 30 秒回答

因为 Agent 执行是有分支、可回溯的过程：一次 Tool Calling 失败要重试，一次规划要分叉多条路径。Git 用"不可变快照 + 指针引用"表达这种结构，Agent 状态也可以这么做——每个状态是不可变节点，转移创建 newNode 而不是原地改，天然支持回溯和分支。

### 🟡 Level 2 · 原理

可变状态的三个麻烦：并发写入难同步、出错难回滚、历史难查询。

不可变快照 + 引用链解决这三点：写操作生成新节点，旧节点保留；回滚就是把指针移回去；历史天然就是一条链。代价是内存/存储开销和引用更新的并发控制——这正是 Git 合并冲突的本质。

### 🟠 Level 3 · 工程实现

```
StateNode { id, parent_id, payload, timestamp }
StateStore: append(node) -> node_id
            checkout(node_id)
            branch(from_node_id)
```

LangGraph 这类框架的状态图与此同构。关键设计：状态节点不可变，转移函数返回新节点。

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划用于 `10-projects/mini-agent-runtime/` 的 State Management 模块。届时要有：节点结构定义、checkout 测试、失败回滚测试。

### 🔥 Level 5 · 追问

- 不可变状态的内存开销怎么控？（增量快照 + 结构共享，和 Git 一样）
- 两个分支合并时冲突怎么处理？（业务层定义 merge 策略，没有通用解）
- 这和 Event Sourcing 什么关系？（Event Sourcing 存事件，这里存快照；可以互相推导）
- 为什么不用简单的深拷贝回滚？（无历史、无分支、并发不安全）

### ⚠️ 易错点

把"借鉴 DAG"理解成"用 Git 当数据库"。Git 是版本控制工具，不是运行时状态存储——这里借鉴的是**设计思想**，不是直接用它。

### 🔗 相关知识

`State Management` · `Event Sourcing` · `LangGraph` · `并发控制`
