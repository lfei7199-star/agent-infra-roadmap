# Python 最小工程环境

> 状态：🟡 学习中（笔记已就位，待本人复跑实验）
> Day 1 · 2026-12-03

---

## 1. 一句话理解

Python 工程环境 = **一个确定的解释器版本 + 一个隔离的依赖空间 + 一份可复现的依赖声明**，让"在我机器上能跑"变成"在任何机器上都能跑"。

---

## 2. 为什么需要？

Agent 项目是依赖地狱的重灾区：LLM SDK、异步框架、向量库、评测工具各自的依赖版本经常互相冲突。

具体痛点：

- 系统 Python 被多个项目共用，装一个包可能搞坏另一个
- 今天能跑的代码，下周 `pip install` 后行为变了
- 招聘方 clone 你的仓库，`pip install -r requirements.txt` 报错——工程能力直接归零
- CI/CD 需要确定性：同一个 commit 必须得到同一个结果

**不解决的代价：** 你的项目只能在你自己的机器上跑，这等于没有项目。

---

## 3. 核心原理

### 3.1 解释器版本是第一约束

`python --version` 不是形式主义。3.10 / 3.11 / 3.12 在 `asyncio`、`typing`、错误提示上都有实际差异。Agent Runtime 大量依赖异步语义，版本漂移会直接改变行为。

**关键认知：** 虚拟环境绑定的是某个具体解释器，它不能跨大版本通用。

### 3.2 虚拟环境的本质是路径重定向

`.venv/` 不是一个独立的 Python，而是一层路径隔离：

```
.venv/
├── pyvenv.cfg          # 记录 home = 基础解释器路径
├── bin/python          # 指向基础解释器的软链/副本
└── lib/pythonX.Y/site-packages/   # 独立的依赖安装目录
```

激活环境（`source .venv/bin/activate`）实际做的是：把 `.venv/bin` 插到 `PATH` 最前面，让 `python` / `pip` 解析到这个环境里的那一份。

**所以：** 激活环境不会"切换解释器版本"，只会"切换用哪份 site-packages"。

### 3.3 依赖声明的两层结构

| 文件 | 角色 | 特点 |
|------|------|------|
| `pyproject.toml` | **意图层**：声明这个项目需要什么 | 人写，语义化，含版本范围 |
| `requirements.txt` / `uv.lock` | **锁定层**：声明这次实际装了什么 | 工具生成，精确版本 + hash |

只提交意图层 = 不可复现；只提交锁定层 = 不知道为什么装这些。**两层都要有。**

`pyproject.toml` 的核心结构（PEP 621）：

```toml
[project]
name = "mini-agent-runtime"
version = "0.1.0"
requires-python = ">=3.11"
dependencies = [
    "httpx>=0.27",
    "pydantic>=2.6",
]

[project.optional-dependencies]
dev = ["pytest>=8.0", "ruff>=0.5"]
```

### 3.4 import 路径解析顺序

`import x` 时 Python 按 `sys.path` 顺序找：

1. 脚本所在目录（或当前工作目录）
2. `PYTHONPATH`
3. 标准库
4. 当前环境的 `site-packages`

**这个顺序解释了 90% 的"为什么导入的不是我以为的那个模块"**——当前目录优先级高于 site-packages，所以你的本地文件可能遮蔽了已安装的包。

---

## 4. 工作机制

```
开发者写 pyproject.toml（意图）
        ↓
选定解释器版本 → 创建 .venv（隔离）
        ↓
pip/uv install → 依赖装进 .venv/site-packages
        ↓
生成 requirements.txt / lock（锁定）
        ↓
运行代码：解释器按 sys.path 顺序解析 import
        ↓
他人 clone → 建同版本 venv → 按 lock 安装 → 得到同一运行结果
```

---

## 5. 最小代码实验

见 [`examples/env_probe.py`](examples/env_probe.py)。

```bash
# 1. 建环境
python3.11 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate

# 2. 跑探针
python examples/env_probe.py

# 3. 观察输出：
#    - sys.executable 是否指向 .venv
#    - sys.prefix != sys.base_prefix（说明确实在虚拟环境里）
#    - sys.path 第一项是什么
```

**要回答的问题：** 激活环境前后，`sys.executable` 和 `sys.prefix` 分别变了没有？为什么？

---

## 6. Agent Infra 中的应用

- **Agent Runtime 的依赖冲突**：Agent 框架常同时依赖多个 LLM SDK，各自 pinned 不同版本的 `httpx`。环境隔离是第一道防线，进程隔离是第二道。
- **工具插件沙箱**：外部工具可能要求特定版本的库。架构上要么隔离环境，要么隔离进程——这正是 Tool Manager 要处理的工程问题。
- **Benchmark 可复现性**：评测报告必须绑定依赖 lock 文件，否则"性能提升 20%"可能只是依赖升级带来的。
- **CI/CD**：GitHub Actions 里 `setup-python` + `pip install -r requirements.txt` 是最小可复现流水线。

---

## 7. 工程问题

### Problem

本地跑得好好的评测脚本，CI 上报 `ImportError: cannot import name 'X' from 'pydantic'`。

### Analysis

三个常见根因：

1. 本地装的是 pydantic v2，CI 按 `requirements.txt` 装成了 v1（声明里只写了 `pydantic`，没锁版本）
2. 本地的 `.venv` 里有一个"意外装上的"依赖，代码偷偷依赖了它，但没写进声明
3. 解释器版本不同，某个包在不同版本下解析到不同实现

### Solution

- `pyproject.toml` 写清 `requires-python` 和版本下界
- 提交 lock 文件，CI 用 lock 安装而非重新解析
- 加一个"冷启动验证"步骤：删掉 `.venv` 重建，只按声明安装，跑一遍测试

### Trade-off

| 优点 | 代价 |
|------|------|
| 结果可复现 | lock 文件需要随依赖变更更新 |
| CI 报错能定位到具体版本 | 锁死版本会错过安全补丁，需要定期升级 |
| 新人上手只需一条命令 | 多一层工具（uv / poetry）要学 |

---

## 8. 常见八股

**Q1：venv 和 conda 的区别？**
venv 是 Python 标准库自带的轻量环境隔离，只隔离 site-packages；conda 是跨语言的包+环境管理器，能管理非 Python 依赖和解释器版本本身。Agent 项目一般用 venv/uv 足够，只有在需要 CUDA 等非 Python 依赖时才上 conda。

**Q2：`pyproject.toml` 和 `requirements.txt` 该提交哪个？**
都提交。前者是意图（我要什么），后者是锁定（这次装了什么）。只提交前者不可复现，只提交后者无法解释为什么装这些。

**Q3：为什么不要 `pip install` 到系统 Python？**
Linux/macOS 系统工具本身依赖 Python，覆盖系统包可能导致系统工具崩溃；PEP 668 在新发行版上已经默认禁止这么做（externally-managed-environment）。

**Q4：`ModuleNotFoundError` 怎么排查？**
按 `sys.path` 顺序查：① 是否激活了正确的环境 ② `sys.executable` 指向哪 ③ 包是否真的装在这个环境里 ④ 本地文件是否遮蔽了包名 ⑤ 是否循环依赖。

**Q5：`python -m pip` 和 `pip` 有什么区别？**
`python -m pip` 明确用当前 `python` 对应的 pip，避免"python 是 A 环境、pip 是 B 环境"的错配。在有多个 Python 的机器上强烈建议永远用 `python -m pip`。

---

## 9. 高频追问

- 为什么激活环境后 `python --version` 没变？（因为它只切 site-packages，不切解释器）
- 如果依赖包要求 Python 3.12，但项目用 3.11，怎么办？（换解释器重建 venv，或换包版本，不要硬装）
- lock 文件要不要提交到 Git？（应用项目：要；库项目：通常不要）
- 同一个项目能同时支持 Python 3.10 和 3.12 吗？（能，但要 CI 矩阵测试）
- 如何在不激活环境的情况下运行脚本？（直接用 `.venv/bin/python script.py`）
- 为什么 CI 里不需要 activate？（直接指定解释器路径更可靠）

---

## 10. 面试回答

**30 秒版本**

> 我用 `pyproject.toml` 声明依赖意图，用 venv/uv 做环境隔离，再提交 lock 文件保证可复现。关键点是虚拟环境只隔离 site-packages、不切换解释器版本，所以 `requires-python` 必须显式声明。CI 里我用同一份 lock 冷启动安装，避免本地和线上依赖漂移。

**2 分钟版本**

> 我把它拆成三层：解释器、环境、依赖声明。
>
> 解释器是硬约束——Agent Runtime 大量用 asyncio，3.10 到 3.12 的行为有差异，所以 `requires-python` 要写死范围。环境层我用 venv，本质是 `pyvenv.cfg` 加上独立的 site-packages，激活只是把 `.venv/bin` 提到 PATH 前面，所以它不切 Python 版本，这点很多人搞混。
>
> 依赖声明分两层：`pyproject.toml` 写意图，lock 写实际解析结果。只提交前者不可复现，只提交后者无法解释来源。我用 `python -m pip` 而不是裸 `pip`，避免解释器和 pip 错配。
>
> 踩过的坑是本地有"意外依赖"——开发环境里装了但没写进声明，CI 冷启动就炸。所以我把"删掉 .venv 重建再跑测试"当成发版前的必做验证。

**深挖版本**

> 往深了说，`import` 的解析顺序才是很多诡异 bug 的根源。`sys.path` 第一项是脚本所在目录，优先级高于 site-packages，所以本地一个同名文件会静默遮蔽已安装的包。在一个有几十个插件的 Agent 系统里，这类遮蔽会导致"代码没改但行为变了"。
>
> 再往工程层面，环境隔离解决的是单进程内的依赖冲突。但 Agent Runtime 里如果不同工具要求互斥的依赖版本（比如两个 SDK pinned 不同 httpx 大版本），环境隔离就不够了，必须上进程隔离——工具作为独立子进程运行，通过 IPC 通信。这是 Tool Manager 架构设计的一个关键 trade-off：进程隔离更干净，但引入序列化开销和生命周期管理复杂度。

---

## 11. 我的项目

暂无。计划首次用于 `10-projects/mini-agent-runtime/`：

- 用 `requires-python = ">=3.11"`
- 依赖 lock 随项目提交
- CI 做冷启动验证

> 状态：⚪ 尚未落地，落地后把本节改成实际实现 + 路径引用。

---

## 12. 易错点

- ❌ 以为 `activate` 会切换 Python 版本——它只切 site-packages
- ❌ 裸用 `pip` 而不带 `python -m`，导致装到错误环境
- ❌ `requirements.txt` 只写包名不锁版本，CI 解析出不同结果
- ❌ 本地文件与第三方包同名（如自己写个 `http.py`），静默遮蔽
- ❌ `.venv` 没进 `.gitignore`，提交进仓库
- ❌ 在 Windows 上照抄 `source .venv/bin/activate`（应该用 `.venv\Scripts\activate`）

---

## 13. 延伸学习

- PEP 621（pyproject.toml 项目元数据标准）
- PEP 668（externally-managed-environment）
- `uv` 的依赖解析与 lock 机制
- `importlib` 与 `sys.meta_path`
- 多 Python 版本管理：`pyenv` / `uv python`

---

## 14. References

- Python 官方文档 — venv：https://docs.python.org/3/library/venv.html
- PEP 621：https://peps.python.org/pep-0621/
- PEP 668：https://peps.python.org/pep-0668/
- uv 文档：https://docs.astral.sh/uv/
