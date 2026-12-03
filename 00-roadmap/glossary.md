# Day 1 概念与指令字典（Glossary）

> **作用**：把 Day 1 规划中出现的全部「概念」和「指令」集中定义，作为今天所有笔记、代码、八股的共同术语底座。
> **用法**：遇到不懂的词先查这里；查完还不清楚，再展开对应笔记。
> **标注**：🔴 = 今天必须能自己讲出来；🟡 = 今天认识即可，后面展开。

---

## 0. 这份字典怎么用

Day 1 的知识树是这样的，字典的每个章节对应树上的一个分支：

```
Day 1
├── Python（§1 概念 / §2 语法指令）
│   ├── 数据结构：variable / dict / list / tuple
│   ├── 函数：function / *args / **kwargs
│   ├── 类型：type hint / Optional / Any
│   ├── 机制：exception / decorator / generator / context manager
│   └── 工程：class / package / venv / .env
├── Linux（§3 指令 / §4 概念）
│   ├── 10 个基础命令 + ps / kill / curl / lsof / ss
│   └── Process / PID / Port / Socket / HTTP Server
├── Git（§5）
│   └── init / status / add / commit / diff / branch / remote / push
└── Agent Engineering（§6）
    └── Tool / Registry / Selection / Execution / Timeout / Retry / Schema
```

---

## 1. Python 概念字典

### 1.1 数据结构

| 概念 | 一句话含义 | Day 1 里的角色 |
|------|-----------|---------------|
| 🔴 **variable 变量** | 一个名字绑定到某个对象；名字不是盒子，是标签 | Tool 的参数、返回值都靠变量传递 |
| 🔴 **dict 字典** | key → value 的映射表，查找平均 O(1) | **今天最重要的结构**：Tool 定义、Tool Registry、execute 参数全是 dict |
| 🔴 **list 列表** | 有序、可变的序列，可放任意类型 | 工具清单、消息历史、多步结果 |
| 🟡 **tuple 元组** | 有序、**不可变**的序列 | 八股必问「list vs tuple」；不可变性让它可作 dict 的 key |
| 🟡 **key / value** | dict 里的索引与它指向的数据 | `tool["name"]` 里 `name` 是 key，`"calculator"` 是 value |
| 🟡 **hashable 可哈希** | 能被 hash()、可作 dict key 的对象 | 解释「为什么 list 不能当 dict 的 key」 |

**dict 必记操作**（今天会反复用）：

```python
tool["name"]        # 取值，key 不存在会 KeyError
tool.get("name")    # 取值，不存在返回 None（更安全）
tool.keys()         # 所有 key
tool.values()       # 所有 value
tool.items()        # 所有 (key, value) 对
"name" in tool      # 判断 key 是否存在
```

### 1.2 函数与类型

| 概念 | 一句话含义 | Day 1 里的角色 |
|------|-----------|---------------|
| 🔴 **function 函数** | 可复用的代码块：输入 → 处理 → 输出 | **Agent 里的 Tool 本质就是一个函数** |
| 🔴 **type hint 类型注解** | `a: float` / `-> float`，给人和工具看的提示，运行时不强制 | Tool 的签名必须写清楚，否则 LLM 不知道怎么传参 |
| 🟡 **`str` / `int` / `float` / `bool`** | 四种基础类型：字符串 / 整数 / 浮点 / 布尔 | 参数 Schema 里的基本数据类型 |
| 🟡 **`list[str]`** | 泛型写法：元素是 str 的列表（Python 3.9+） | 比 `List[str]`（旧写法）更简洁 |
| 🟡 **`dict[str, str]`** | key 和 value 都是 str 的字典 | 描述 Tool 参数的典型写法 |
| 🟡 **`Optional[str]`** | 可以是 `str`，也可以是 `None` | 可选参数；Python 3.10+ 可写 `str \| None` |
| 🟡 **`Any`** | 任意类型，`typing` 里的逃生舱 | `execute_tool(...) -> Any`，因为工具返回类型不固定 |
| 🔴 **`*args`** | 可变位置参数，收成 tuple | 八股题；理解函数签名灵活性 |
| 🔴 **`**kwargs`** | 可变关键字参数，收成 dict | **`self.function(**arguments)` 的核心语法** |

### 1.3 机制（第一批八股涉及）

| 概念 | 一句话含义 | 为什么 Agent 工程需要 |
|------|-----------|---------------------|
| 🔴 **exception 异常** | 运行时错误的信号；`raise` 抛出，`try/except` 捕获 | **Tool 随时可能失败**，不捕获就整个 Agent 崩 |
| 🟡 **list vs tuple** | 可变 vs 不可变；tuple 更省内存、可作 key | 八股 1；数据结构的选型意识 |
| 🟡 **GIL** | 全局解释器锁：同一时刻只有一个线程执行 Python 字节码 | 八股 3；解释为什么 CPU 密集用多进程、IO 密集用多线程/async |
| 🟡 **decorator 装饰器** | 不改原函数代码，在外面包一层增强功能 | 八股 5；未来的 retry / timeout / logging 都靠它 |
| 🟡 **generator 生成器** | 用 `yield` 惰性产出值，不一次性占满内存 | 八股 6；流式输出、大文件处理 |
| 🟡 **context manager** | `with` 语句管理的资源协议（`__enter__` / `__exit__`） | 八股 7；确保资源一定被释放 |
| 🟡 **`is` vs `==`** | `is` 比身份（内存地址 id），`==` 比值 | 八股 9；`is None` 用 is，值比较用 == |
| 🟡 **浅拷贝 / 深拷贝** | `copy.copy` 只拷外层；`copy.deepcopy` 递归拷嵌套对象 | 八股 10；Agent 状态快照必须深拷贝 |

### 1.4 工程相关

| 概念 | 一句话含义 | Day 1 里的角色 |
|------|-----------|---------------|
| 🔴 **class 类** | 对象的模板，封装「状态 + 行为」 | 把 Tool 写成类：`name` / `description` / `function` + `execute()` |
| 🟡 **`__init__`** | 构造函数，创建对象时初始化状态 | `Tool(name=..., description=..., function=...)` |
| 🟡 **`self`** | 实例自身的引用 | `self.function(**arguments)` 调用实例里存的函数 |
| 🟡 **package 包** | 含 `__init__.py` 的目录，用来组织模块 | 未来把 Tool 按域拆成包 |
| 🟡 **venv 虚拟环境** | 隔离 site-packages，让项目依赖互不干扰 | 昨天已建，今天继续用 |
| 🔴 **`.env` / API Key** | 密钥放 `.env`，**永远不进 Git** | `.gitignore` 必须忽略 `.env`，只提交 `.env.example` |
| 🔴 **Validation → Execution → Output** | Tool 调用的标准流水线：先校验参数，再执行，再返回结果 | 今天写 Tool Registry 时要体现这个结构 |

---

## 2. Python 语法 / 指令字典

| 语法 / 指令 | 做什么 | 示例 |
|------------|--------|------|
| `python -m venv .venv` | 创建虚拟环境（`-m` 表示运行模块） | `python -m venv .venv` |
| `source .venv/bin/activate` | 激活环境（Windows 用 `.venv\Scripts\activate`） | 激活后 `python` 指向 venv |
| `python --version` | 查看解释器版本 | `Python 3.13.14` |
| `pip --version` | 查看 pip 版本及其归属环境 | 确认 pip 和 python 是同一套 |
| `python -m http.server 8000` | 在当前目录起一个静态 HTTP 服务，监听 8000 端口 | **今天的 Linux 实验核心** |
| `raise ValueError(...)` | 主动抛出异常 | 参数非法、未知 Tool 时用 |
| `try: ... except X as e: ...` | 捕获并处理异常 | `except ValueError as e: print(e)` |
| `def f(...) -> T:` | 定义函数并声明返回类型 | `def calculator(...) -> float:` |
| `lambda` | 匿名函数（单行小函数） | 排序、回调时常见 |
| `f"{var}"` | f-string 格式化字符串 | `f"Unknown tool: {tool_name}"` |

---

## 3. Linux 指令字典

### 3.1 今天要形成肌肉记忆的 10 个命令

| 命令 | 做什么 | 常用形式 | 今天用在哪 |
|------|--------|---------|-----------|
| `pwd` | print working directory，显示当前路径 | `pwd` | 确认自己在哪 |
| `ls` | 列出目录内容 | `ls -la`（详细 + 含隐藏文件） | 看仓库结构 |
| `cd` | change directory，切换目录 | `cd agent-infra-roadmap` | 进入项目 |
| `mkdir` | 创建目录 | `mkdir -p a/b/c`（递归创建） | 建笔记目录 |
| `touch` | 创建空文件 / 更新时间戳 | `touch note.md` | 快速建文件 |
| `cat` | 输出文件全部内容 | `cat file.md` | 看文件内容 |
| `cp` | 复制文件 / 目录 | `cp -r src dst`（递归） | 备份 |
| `mv` | 移动 / 重命名 | `mv old.md new.md` | 整理文件 |
| `rm` | 删除 | `rm file` / `rm -r dir` | ⚠️ 删除前想清楚 |
| `grep` | 在文本里搜索匹配行 | `grep -n "tool" file.py` | 在代码里找关键词 |

### 3.2 额外掌握的 4 个命令

| 命令 | 做什么 | 常用形式 | 为什么重要 |
|------|--------|---------|-----------|
| `ps` | process status，查看进程 | `ps aux \| grep python` | 确认 Agent 服务真的在跑 |
| `kill` | 给进程发信号 | `kill -TERM <pid>` / `kill -9 <pid>` | 停止卡死的服务；对应 Tool timeout |
| `curl` | 发 HTTP 请求 | `curl http://localhost:8000` | 验证 HTTP 服务返回值 |
| `lsof` | list open files，查端口占用 | `lsof -i :8000` | 找出谁占着 8000 端口 |
| `ss` | socket statistics，查监听端口 | `ss -lntp` | 面试标准答案：「怎么确认服务监听了端口」 |

### 3.3 今天的组合实验

```bash
# 终端 A：起服务
python -m http.server 8000

# 终端 B：验证
curl http://localhost:8000     # 发 HTTP 请求，看到目录列表
ps aux | grep python           # 找到这个 Python 进程
lsof -i :8000                  # 或 ss -lntp，确认 8000 被监听
kill -TERM <pid>               # 优雅停止
```

这条链路就是未来 Agent Backend 的最小模型：

```
Python Process → HTTP Server → Port 8000 → curl → HTTP Request
```

---

## 4. Linux 概念字典

| 概念 | 一句话含义 | 为什么 Agent Infra 需要 |
|------|-----------|----------------------|
| 🔴 **Process 进程** | 程序的一次执行实例，有独立的地址空间和资源 | Agent 的每个工具可以作为独立进程跑，实现依赖隔离 |
| 🟡 **Thread 线程** | 进程内的执行单元，共享进程地址空间 | 八股 11；受 GIL 限制，适合 IO 密集 |
| 🔴 **PID** | Process ID，进程的唯一编号 | `kill <pid>` 靠它定位进程 |
| 🔴 **端口 port** | 0–65535 的 16 位数字，标识主机上的一个服务 | Agent 服务必须监听端口才能被调用 |
| 🟡 **Socket** | IP 地址 + 端口，构成通信端点 | HTTP、RPC 的底层 |
| 🔴 **HTTP Server** | 监听端口、接收并响应 HTTP 请求的程序 | 未来把 Agent 包装成服务 |
| 🟡 **环境变量** | 进程外部的键值对配置 | API Key 通过环境变量注入，不硬编码 |

---

## 5. Git 指令与概念字典

### 5.1 三个区域（必须先分清）

| 概念 | 一句话含义 |
|------|-----------|
| 🔴 **working tree 工作区** | 你正在编辑的文件，肉眼看到的那份 |
| 🔴 **staging area 暂存区** | `git add` 之后、commit 之前的中间快照 |
| 🔴 **repository 仓库** | `git commit` 之后，对象库里永久保存的快照 |

### 5.2 指令

| 指令 | 做什么 | 今天的用法 |
|------|--------|-----------|
| `git clone <url>` | 把远端仓库复制到本地 | 第一次拿仓库 |
| `git init` | 在当前目录初始化新仓库 | 建本地实验仓库时 |
| 🔴 `git status` | 看工作区 / 暂存区状态 | 每次提交前必看 |
| 🔴 `git diff` | 看**工作区 vs 暂存区**的改动 | 提交前确认改了什么 |
| 🔴 `git add .` | 把当前目录所有改动放进暂存区 | 注意：不会提交，只是准备 |
| 🔴 `git commit -m "..."` | 把暂存区的快照写入仓库，生成新 commit | 用规范前缀 |
| `git branch` | 查看 / 创建分支 | 实验隔离 |
| `git remote -v` | 查看远程仓库地址 | 确认 origin 指向哪 |
| `git pull` | 拉取远端更新并合并 | push 前先 pull |
| 🔴 `git push` | 把本地 commit 推到远端 | 今天至少推一次 |

### 5.3 commit message 前缀（本仓库规范）

```
feat:       新功能
fix:        修复问题
docs:       学习笔记
refactor:   重构
test:       测试
perf:       性能优化
experiment: 实验
review:     复习
```

Git History 本身就是可搜索的学习日志：

```bash
git log --oneline --grep="experiment:"
```

---

## 6. Agent 工程概念字典

### 6.1 核心链路

| 概念 | 一句话含义 | 今天的代码对应 |
|------|-----------|---------------|
| 🔴 **LLM** | 大语言模型：根据上下文生成文本，本身不能执行动作 | 今天先不接，留出接口 |
| 🔴 **Agent** | 能感知输入、做决策、调用工具达成目标的系统 | `execute_tool` 是它的第一步 |
| 🔴 **Tool 工具** | 一个可被 Agent 调用的函数，有名字、描述、参数 | `calculator` / `search` / `get_weather` |
| 🔴 **Tool Registry 工具注册表** | 工具名 → 工具对象的映射，让 Agent 能按名字找工具 | `tools = {"calculator": calculator, ...}` |
| 🟡 **Tool Selection 工具选择** | LLM 根据工具描述，决定调用哪个工具 | 今天先手写工具名，未来交给 LLM |
| 🔴 **Tool Execution 工具执行** | 按名字取出工具、传参、调用、返回结果 | `execute_tool(name, arguments)` |
| 🔴 **Tool Calling** | 上述整条链路：选择 → 参数 → 执行 → 结果回传 | 今天的最小闭环 |

### 6.2 可靠性概念（今天先认识，后面展开）

| 概念 | 一句话含义 | 为什么要提前认识 |
|------|-----------|-----------------|
| 🔴 **Tool Timeout** | 工具在规定时间内没返回 | 30 秒没响应怎么办——今天的工程思考题 1 |
| 🔴 **Tool Error** | 工具返回了结果，但结果是错误 | 和 Timeout 的区别：一个没返回，一个返回了坏结果 |
| 🔴 **Retry 重试** | 失败后再试一次 | 思考题 5：转账这种有副作用的操作能简单重试吗？ |
| 🟡 **Fallback 降级** | 主方案失败时走备用方案 | 未来 Retry 用尽后的兜底 |
| 🔴 **Schema 参数模式** | 描述工具参数的结构、类型、必填项 | 为什么 Tool 需要参数 Schema——思考题 + 八股 30 |
| 🔴 **副作用 side effect** | 对外部世界产生实际改变（转账、发邮件、删数据） | 决定「能不能重试」的关键 |
| 🟡 **幂等 idempotent** | 执行多次和执行一次效果相同 | 有副作用的工具要设计成幂等才能安全重试 |
| 🟡 **Observability 可观测性** | Log / Metrics / Trace，让执行过程可追问 | 「失败怎么记录」的答案 |

### 6.3 Agent Runtime 的组成（今天只要认识名字）

| 组件 | 作用 | 今天的状态 |
|------|------|-----------|
| Context | 当前对话 / 任务上下文 | ⚪ 未实现 |
| Memory | 跨轮次记忆 | ⚪ 未实现 |
| 🔴 Tool Manager | 管理工具的注册、选择、执行、失败处理 | 🟡 今天的 `execute_tool` 是它的**第一块砖** |
| Execution Engine | 驱动 Agent 循环执行 | ⚪ 未实现 |
| State | 执行状态快照 | ⚪ 未实现 |
| Retry / Timeout | 可靠性机制 | ⚪ 未实现 |
| Observability | 日志 / 指标 / 链路追踪 | ⚪ 未实现 |

**今天要记住的一句话**：`basic_tool.py` 看起来简单，但它就是未来 Tool Manager 的第一块砖。V1 是 Registry + Execution，V2 加 Validation，V3 加 Timeout + Retry，V4 接 LLM，V5 长成完整 Runtime。

---

## 7. 用 Python dict 储存这些概念（呼应 Day 1 主题）

这份字典本身就是一个巨大的 dict。用代码表示，长这样：

```python
# 这就是 Day 1 要掌握的 dict —— 用它来储存概念性内容
CONCEPTS: dict[str, dict[str, str]] = {
    "calculator": {
        "category": "Python",
        "meaning": "一个执行算术运算的函数",
        "role": "今天第一个 Tool",
    },
    "dict": {
        "category": "Python 数据结构",
        "meaning": "key → value 的映射，查找 O(1)",
        "role": "Tool Registry 的底层结构",
    },
    "curl": {
        "category": "Linux 指令",
        "meaning": "发 HTTP 请求",
        "role": "验证 HTTP 服务是否工作",
    },
    "tool_registry": {
        "category": "Agent 工程",
        "meaning": "工具名 → 工具对象的映射",
        "role": "让 Agent 能按名字找到工具",
    },
}

# 练习：把 §1–§6 的概念按这个结构补全
# 每补一个，就问自己：我能用自己的话讲出来吗？
```

**为什么用 dict 而不是 list？** 因为要按名字（key）快速查找——这正是 Tool Registry 要用 dict 的原因。数据结构的选择是由访问模式决定的，不是随便选的。

---

## 8. 查词自检（先别看答案，自己答）

1. `dict` 和 `list` 的查找复杂度差多少？为什么 Tool Registry 用 dict？
2. `**kwargs` 在 `self.function(**arguments)` 里做了什么？
3. `Tool Timeout` 和 `Tool Error` 有什么本质区别？
4. 为什么说有副作用的工具不能简单 Retry？
5. `ps aux | grep python` 里的 `|` 是什么意思？
6. `git add` 之后、`git commit` 之前，改动在哪个区域？

> 这 6 题答不上来没关系——**标记出来**，它们就是你今天重点要补的地方。
> 答完再对照 §1–§6，看哪里理解偏了。

---

## 相关笔记

- 昨天（工程环境）：`01-foundation/python/python.md`、`git.md`、`linux.md`
- 今天（语言基础）：待建 `python-basic.md` / `git-basic.md` / `linux-basic.md`
- 今天的八股：`09-interview/python.md`、`09-interview/linux.md`、`09-interview/git.md`
- 每日记录：`11-retrospective/daily/2026-12-03.md`
