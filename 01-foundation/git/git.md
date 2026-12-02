# Git 最小工作流

> 状态：🟡 学习中（笔记已就位，待本人复跑实验）
> Day 1 · 2026-12-03

---

## 1. 一句话理解

Git 用**快照构成的有向无环图**记录每一次变更，让"我改了什么、为什么改、能不能回去"变成可查询的事实——在这个仓库里，Git History 本身就是学习轨迹。

---

## 2. 为什么需要？

对这个仓库而言，Git 不只是版本控制工具，它是 Rules 里写死的产出物：

- **Rule 5**：每个学习周期必须产生 Git Commit
- 招聘方看的是 Git History，不是你写在简历上的"熟悉 Git"
- 实验做崩了要能回到上一个可运行状态
- Benchmark 结果必须绑定到具体 commit，否则无法复现

**不解决的代价：** 学习过程不可追溯，工程资产无法验证。

---

## 3. 核心原理

### 3.1 快照模型，不是差异模型

Git 每次 commit 存的是**整个项目树的状态**（用 tree/blob 对象表示），不是"相对上一次改了哪几行"。相同内容只存一份（内容寻址，SHA-1/SHA-256 哈希）。

**推论：** commit 很轻量（共享未变对象），但"回到过去"是瞬间的——checkout 一个 commit 就是重建那棵快照树。

### 3.2 四个区域

```
工作区 (working tree)
    ↓ git add
暂存区 (index / staging area)
    ↓ git commit
本地仓库 (.git/objects)
    ↓ git push
远程仓库 (origin)
```

**关键认知：** `git add` 不是"准备提交"，而是"把当前内容的快照放进暂存区"。之后你再改工作区文件，commit 提交的仍是暂存区里的那份。

### 3.3 commit 是 DAG 节点，branch 只是指针

每个 commit 有父节点，形成有向无环图。`main` / `feature/xxx` 只是指向某个 commit 的可移动指针。`git commit` 做的是：创建一个新节点，然后把当前分支指针往前移一格。

**推论：** 分支廉价（就是一个 40 字节的引用文件），所以应该多用。

### 3.4 commit message 规范（本仓库采用）

```
feat:      新功能
fix:       修复问题
docs:      学习笔记
refactor:  重构
test:      测试
perf:      性能优化
experiment: 实验
review:    复习
```

例：
```
docs: add agent loop notes
feat: implement basic tool calling
experiment: compare sync and async tool execution
fix: handle tool timeout
```

**为什么重要：** Git History 本身就是可搜索的学习日志。`git log --oneline --grep="experiment:"` 能立刻列出所有实验。

---

## 4. 工作机制

```
修改文件（工作区）
   ↓ git add <file>
暂存区记录快照
   ↓ git commit -m "docs: ..."
本地仓库新增 DAG 节点，当前分支指针前移
   ↓ git push -u origin <branch>
远端引用更新
   ↓ 他人 git clone / pull
得到同一份快照树
```

---

## 5. 最小代码实验

见 [`examples/git_workflow_demo.sh`](examples/git_workflow_demo.sh)。

```bash
bash examples/git_workflow_demo.sh
```

脚本会在临时目录里完整演示：init → config → add → commit → log → branch → 修改 → 第二 commit → merge → 查看 DAG。

**要回答的问题：**

1. `git log --oneline --graph` 画出来的图，节点之间的箭头方向是什么含义？
2. 在 feature 分支上的 commit，merge 回 main 后 DAG 是什么形状？
3. 如果只 `git add` 不 `git commit`，`git status` 显示什么？

---

## 6. Agent Infra 中的应用

- **Benchmark 可复现**：评测报告必须写明 commit hash，否则"性能提升"无法归因到具体改动
- **Agent 状态管理借鉴 DAG**：LangGraph 这类框架的状态图思想与 Git DAG 同源——节点是有序的、可回溯的、可分支的
- **多 Agent 协作的版本语义**：当多个 Agent 同时修改共享上下文时，"合并"问题本质上就是 Git 要解决的冲突问题
- **失败回滚**：Agent Runtime 的策略改动如果导致成功率下降，要能快速 `git revert` 而不是手改

---

## 7. 工程问题

### Problem

初始化仓库后第一次 `git push` 被拒：`Updates were rejected because the remote contains work that you do not have locally.`

### Analysis

远端有本地没有的 commit（常见原因：在 GitHub 网页上创建了 README 或 LICENSE）。本地 history 不是远端 history 的祖先。

### Solution

```bash
git pull --rebase origin main    # 把本地 commit 变基到远端之后
git push -u origin main
```

或者在确认远端内容可丢弃时强推（**本仓库禁止对 main 强推**）。

### Trade-off

| 方案 | 优点 | 代价 |
|------|------|------|
| `pull --rebase` | 历史线性，干净 | 改写本地 commit hash，已分享的分支不能用 |
| `pull --no-rebase` | 安全，不改写历史 | 多一个 merge 节点，历史有分叉 |
| `push --force` | 快 | 可能覆盖他人工作， irreversible |

**原则：** 永远不要对共享分支强推。这个仓库里 `git stash` 也被禁用（实测会破坏本地仓库引用），遇到未提交改动用 `git worktree` 或临时 commit 代替。

---

## 8. 常见八股

**Q1：Git 是快照模型还是差异模型？**
快照模型。每次 commit 保存整个项目树的状态，用内容哈希寻址，未变文件共享对象。和 SVN 的差异模型不同，所以 Git 的分支/回滚都很快。

**Q2：`git add` 之后又改了文件，commit 提交的是哪个版本？**
提交的是暂存区里的那份（add 时的快照），不是工作区当前的。需要重新 `git add` 才能把新改动纳入。

**Q3：`git merge` 和 `git rebase` 的区别？**
merge 保留分叉并生成一个 merge commit；rebase 把当前分支的 commit 逐个重放到目标分支顶端，历史呈线性。rebase 改写 hash，已 push 的提交不要 rebase。

**Q4：branch 的本质是什么？为什么创建分支几乎零成本？**
就是一个指向 commit 的引用文件（`.git/refs/heads/<name>`，40 字节 hash）。创建分支只是写一个文件，不涉及任何文件拷贝。

**Q5：`.gitignore` 已经忽略的文件，怎么让它重新被跟踪？**
`git rm --cached <file>` 从索引移除（保留工作区文件），再提交。或者改 `.gitignore` 后用 `git add -f <file>` 强制添加。

---

## 9. 高频追问

- 为什么 commit message 要有规范？（Git History 作为可搜索的学习日志）
- 如果 commit 写错了一个字，怎么改？（未 push：`git commit --amend`；已 push：新 commit 修正）
- `git status` 里 `??` / `A` / `M` / `D` 分别是什么？（未跟踪 / 新增 / 修改 / 删除）
- 如何查看某个文件某一行的修改历史？（`git blame`）
- 如何把多个 commit 合并成一个？（`git rebase -i`，但本仓库禁止交互式编辑器场景，用 `git reset --soft HEAD~N` 代替）
- 为什么推荐小步 commit？（定位问题快，回滚粒度细）

---

## 10. 面试回答

**30 秒版本**

> Git 是快照模型，每次 commit 存整个项目树，未变文件共享对象，所以分支和回滚很快。我习惯四个区域分清楚：工作区、暂存区、本地仓库、远端。`git add` 是把快照放进暂存区，commit 才落到本地仓库。分支只是指向 commit 的指针，所以廉价、多用。在这个学习仓库里我用 commit message 前缀当学习日志分类。

**2 分钟版本**

> 我按四个区域理解 Git：工作区 → 暂存区 → 本地仓库 → 远程仓库。最容易踩坑的是 `git add` 之后又改文件，commit 提交的仍是暂存区里那份旧快照，这个我实际遇到过。
>
> commit 构成 DAG，branch 只是指向某个节点的指针，所以创建分支几乎零成本。我做实验会开独立分支，跑通再 merge 回主线。
>
> merge 和 rebase 的选择：merge 保留真实历史但多个分叉节点，rebase 线性但改写 hash。原则是已 push 的提交不 rebase。
>
> 在这个 Agent Infra 仓库里，我把 commit message 前缀（feat/fix/docs/experiment/review）当成可搜索的学习日志——`git log --grep="experiment:"` 能立刻列出所有实验记录，这比写日报更有用。Benchmark 报告我也会绑定 commit hash，否则性能数据无法复现。

**深挖版本**

> 往底层说，Git 的内容寻址对象模型是 blob / tree / commit / tag 四种。commit 对象指向一个 tree（根目录快照），tree 指向 blob（文件内容）或其他 tree（子目录）。因为内容相同则 hash 相同，未变文件在不同 commit 间共享同一个 blob，所以快照模型并不浪费空间。
>
> 这个"引用 + 不可变对象"的思想在分布式系统里很常见。Agent Runtime 的状态管理如果做成不可变快照加引用链，就能天然支持回溯和分支——这和 Git 的设计是同构的。代价是状态写入要处理并发引用更新，本质上就是 Git 合并冲突的翻版。
>
> 我在这个仓库里刻意不用 `git stash`（实测在本机破坏过仓库引用），改用临时 commit 或 worktree。这是个真实的工程教训：**工具的"标准做法"在你的具体环境里可能不成立，要有证据。**

---

## 11. 我的项目

本仓库自身就是 Git 工作流的实践场：

- 目录骨架用 `docs: scaffold v1.0 repository structure` 提交
- Day 1 笔记用 `docs: add phase 1 day 1 foundation notes` 提交
- 代码实验用 `feat: add minimal env/git/shell probes` 提交

> commit hash 记录于 `00-roadmap/learning-log.md`。

---

## 12. 易错点

- ❌ 以为 `git add` 之后修改会被自动包含进 commit
- ❌ 对已 push 的提交做 rebase
- ❌ 把 `.venv/` 提交进仓库（必须先配 `.gitignore`）
- ❌ 在共享分支上 `push --force`
- ❌ 用 `git stash` 在本机环境（实测破坏引用，见第 7 节）
- ❌ commit message 写"update"——三个月后完全不知道改了什么

---

## 13. 延伸学习

- Git 内部对象模型（blob / tree / commit / tag）
- `git worktree`（替代 stash 的安全做法）
- `git reflog`（找回"丢失"的 commit）
- Conventional Commits 规范
- 内容寻址存储（CAS）在分布式系统中的应用

---

## 14. References

- Pro Git（中文）：https://git-scm.com/book/zh/v2
- Git 官方文档：https://git-scm.com/docs
- Conventional Commits：https://www.conventionalcommits.org/
