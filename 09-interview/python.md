# Python 面试题库

> 规范：问题 → 原理 → 工程 → 项目 → 追问。不建"问题 + 标准答案"的死记硬背库。

---

## Q1：Python 虚拟环境解决了什么问题？为什么激活环境不会改变 Python 版本？

### 🟢 Level 1 · 30 秒回答

虚拟环境隔离的是 **site-packages**，让不同项目用不同版本的依赖互不干扰。激活只是把 `.venv/bin` 提到 `PATH` 前面，让 `python` / `pip` 解析到这个环境里的那一份——它不切换解释器版本。要换 Python 版本，必须先选定对应解释器再重建环境。

### 🟡 Level 2 · 原理

`.venv/pyvenv.cfg` 里的 `home` 指向基础解释器。`.venv/bin/python` 是它的软链或副本。激活脚本做的事只有一件：修改当前 shell 的 `PATH` 和 `VIRTUAL_ENV`。

所以 `python --version` 不变是正常的——它本来就没打算变。真正的隔离标志是 `sys.prefix != sys.base_prefix`：

```python
import sys
print(sys.executable)     # 指向 .venv
print(sys.prefix)         # .venv 路径
print(sys.base_prefix)    # 基础解释器路径
```

### 🟠 Level 3 · 工程实现

```
pyproject.toml  (意图层：requires-python + 版本范围)
      ↓
python3.11 -m venv .venv  (绑定 3.11 解释器)
      ↓
python -m pip install -e ".[dev]"  (用当前 python 对应的 pip)
      ↓
导出 lock / requirements.txt  (锁定层：精确版本)
      ↓
CI 冷启动按 lock 安装 → 得到同一运行结果
```

三个纪律：

1. `requires-python` 显式声明
2. 永远用 `python -m pip`，不用裸 `pip`
3. 两层声明都提交：意图 + 锁定

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划用于 `10-projects/mini-agent-runtime/`：`requires-python = ">=3.11"`，依赖 lock 随仓库提交，CI 加"删掉 .venv 重建再跑测试"的冷启动验证。

> 落地后必须回填：实际路径 + 遇到的具体问题 + 截图/日志。没有项目证据的 Level 4 就是编的。

### 🔥 Level 5 · 面试官追问

| 追问 | 应答要点 |
|------|----------|
| 为什么不要装到系统 Python？ | PEP 668 已默认禁止（externally-managed-environment）；系统工具自身依赖 Python，覆盖会崩 |
| venv 和 conda 怎么选？ | venv 只隔离 site-packages；conda 能管非 Python 依赖和解释器本身。Agent 项目通常 venv/uv 足够，CUDA 场景才上 conda |
| lock 文件要不要提交？ | 应用项目要，库项目通常不要 |
| import 找不到模块怎么排查？ | 查 `sys.executable` → 包是否在环境里 → 本地文件是否同名遮蔽 → 是否循环依赖 |
| 不激活环境怎么跑脚本？ | 直接用 `.venv/bin/python script.py`，CI 里更可靠 |
| 两个工具要求互斥的 httpx 版本怎么办？ | 环境隔离不够了，必须进程隔离（独立子进程 + IPC） |

### ⚠️ 易错点

- 以为 activate 切换解释器版本
- 裸用 `pip` 导致解释器与 pip 错配
- `requirements.txt` 不锁版本，CI 解析出不同结果
- 本地文件与第三方包同名静默遮蔽

### 🔗 相关知识

`Linux 权限模型` · `进程隔离` · `CI/CD 可复现性` · `Agent Tool Manager`

---

## Q2：`ModuleNotFoundError` 的完整排查路径是什么？

### 🟢 Level 1 · 30 秒回答

按 `sys.path` 解析顺序查：脚本目录 → `PYTHONPATH` → 标准库 → site-packages。实际排查四步：确认激活了正确环境、确认 `sys.executable` 指向哪、确认包装没装到这个环境、确认本地没有同名文件遮蔽。

### 🟡 Level 2 · 原理

`import x` 时解释器按 `sys.path` 顺序找第一个匹配。第一项是脚本所在目录（或当前工作目录），**优先级高于 site-packages**。这意味着你写一个 `http.py` 就能静默遮蔽标准库/第三方包，且不报错——只是行为诡异。

### 🟠 Level 3 · 工程实现

```python
import sys, importlib.util
print("executable:", sys.executable)
print("path:")
for p in sys.path:
    print("  ", p)
spec = importlib.util.find_spec("pydantic")
print("resolved:", spec.origin if spec else "NOT FOUND")
```

`find_spec().origin` 直接告诉你解释器最终加载的是哪个文件——这是最硬的证据。

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划：在 Mini Agent Runtime 的工具加载器里加一个启动自检，打印所有插件模块的 `find_spec().origin`，避免遮蔽。

### 🔥 Level 5 · 追问

- 为什么 `python -m module` 比 `python module.py` 更能避免遮蔽？（前者把当前目录放 sys.path，后者放脚本目录，语义不同）
- 循环依赖报什么错？（`ImportError: cannot import name ... from partially initialized module`）
- editable install (`-e`) 改变了什么？（在 site-packages 放一个 .pth 指向源码目录）

### ⚠️ 易错点

只看报错信息"没有这个模块"，不去查 `find_spec().origin`，结果在本地同名文件问题上绕半天。

### 🔗 相关知识

`importlib` · `sys.meta_path` · `editable install` · `包解析机制`

---

## Q3：为什么 Agent 项目的依赖冲突比普通 Web 项目更严重？

### 🟢 Level 1 · 30 秒回答

因为 Agent 系统要同时集成多个厂商 SDK、向量库、异步框架和评测工具，它们各自 pinned 不同版本的基础依赖（如 `httpx`、`pydantic`）。而且 Agent 强调插件化，第三方工具是运行时加载的，冲突面比固定依赖的 Web 项目大得多。

### 🟡 Level 2 · 原理

依赖解析是约束满足问题。当 A 要求 `httpx<0.27`、B 要求 `httpx>=0.27` 时，无解。Web 项目通常依赖树浅且可控；Agent 项目的依赖树深、更新快、且经常有"测试时才发现的可选依赖"。

### 🟠 Level 3 · 工程实现

三级防线：

1. **环境隔离** — 不同项目用不同 venv
2. **进程隔离** — 互斥依赖的工具作为独立子进程，通过 IPC 通信
3. **接口稳定** — 工具只暴露统一 schema（JSON in / JSON out），内部依赖不泄漏到主进程

```
Agent Runtime (主进程, 依赖集 A)
   ↓ IPC (JSON)
Tool Worker (子进程, 依赖集 B)   ← 互不干扰
```

### 🔴 Level 4 · 项目实现

**尚未落地。** 这是 Phase 4 Tool Manager 的核心设计点，届时需在 Mini Agent Runtime 里验证进程隔离的延迟开销。

### 🔥 Level 5 · 追问

- 进程隔离的代价？（序列化开销、进程生命周期管理、启动延迟）
- 用容器隔离是不是更好？（强隔离但有镜像体积和启动延迟，适合不可信工具）
- 为什么不能靠 `pip install --force-reinstall` 反复切版本？（破坏可复现性，且运行时切换不安全）

### ⚠️ 易错点

把依赖冲突当成"重装一下就好"的本地问题，不做架构级隔离设计。

### 🔗 相关知识

`Tool Manager` · `进程隔离` · `容器` · `Benchmark 可复现性`
