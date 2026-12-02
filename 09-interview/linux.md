# Linux / Shell 面试题库

> 规范：问题 → 原理 → 工程 → 项目 → 追问。

---

## Q1：Agent Runtime 应该如何处理 Tool Timeout？

### 🟢 Level 1 · 30 秒回答

不是简单 `kill -9`。正确序列是：发 SIGTERM 给工具进程组 → 留一个 grace period 让它清理 → 仍不退再发 SIGKILL → 父进程 wait 回收。杀进程组而不是单进程，否则工具 fork 出的孙进程会变孤儿。

```
Agent
 ↓
Tool Manager
 ↓
Timeout (SIGTERM → grace → SIGKILL)
 ↓
Retry / Fallback / Fail
```

### 🟡 Level 2 · 原理

- SIGTERM(15) 可捕获，给进程清理临时文件、关闭连接的机会
- SIGKILL(9) 不可捕获，内核直接回收，会留脏状态
- 子进程 fork 出的孙进程属于同一进程组；只杀父进程，孙进程成孤儿继续跑
- 子进程退出后如果父进程没 `wait`，会变 zombie 占用进程表
- `setsid` 让工具进程成为新会话 leader，便于整组管理

### 🟠 Level 3 · 工程实现

```bash
# 进程级（shell 侧）
timeout -s TERM 10s python tool.py || kill -KILL -$PGID 2>/dev/null
```

```python
# Python 侧
proc = subprocess.Popen(cmd, start_new_session=True)
try:
    proc.wait(timeout=10)
except subprocess.TimeoutExpired:
    os.killpg(proc.pid, signal.SIGTERM)
    try:
        proc.wait(timeout=2)
    except subprocess.TimeoutExpired:
        os.killpg(proc.pid, signal.SIGKILL)
        proc.wait()
```

`start_new_session=True` 对应 `setsid`，让 `killpg` 能覆盖整棵子进程树。

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划用于 `10-projects/mini-agent-runtime/` 的 Tool Manager：工具作为独立子进程 + `start_new_session` + 分级超时 + stdout/stderr 分离采集。

> 落地时必须补：真实 benchmark（超时清理耗时）、失败案例（孙进程逃逸）、以及可复现的测试脚本。

### 🔥 Level 5 · 面试官追问

| 追问 | 应答要点 |
|------|----------|
| 工具不幂等怎么办？ | 重试前要判断副作用；用幂等键或只读化设计；不确定就不重试 |
| 为什么不能无限 Retry？ | 雪崩效应、成本失控；要有次数上限 + exponential backoff + circuit breaker |
| Exponential Backoff 是什么？ | 每次重试间隔指数增长，加 jitter 避免 thundering herd |
| 什么时候该 Retry？ | 瞬时错误（网络抖动、429、503）该重试；确定性错误（400、参数错）不该 |
| 怎么区分 Timeout 和业务失败？ | 退出码 + 信号来源 + 结构化错误码；超时是"没在时限内返回"，业务失败是"返回了错误" |
| 怎么记录这次失败？ | Trace span + 结构化日志（tool_name / duration / exit_code / retry_count） |
| 10000 个 Agent 同时调用呢？ | 进程池限流 + 信号量 + 队列；无限起进程会打爆 PID 和内存 |

### ⚠️ 易错点

- 只杀父进程，留孙进程孤儿
- 直接 SIGKILL，不给清理机会
- 不 wait 回收，堆积 zombie
- 对所有错误一律重试（包括不可重试的业务错误）

### 🔗 相关知识

`Retry` · `Idempotency` · `Circuit Breaker` · `Observability` · `进程隔离` · `Distributed Systems`

---

## Q2：`2>&1 > file` 和 `> file 2>&1` 有什么区别？为什么顺序敏感？

### 🟢 Level 1 · 30 秒回答

`2>&1 > file`：先把 stderr 指向"当前 stdout 指向的地方"（通常是终端），再把 stdout 重定向到 file。结果错误仍在终端，正常输出进文件。

`> file 2>&1`：先把 stdout 指向 file，再让 stderr 指向"stdout 现在指向的地方"（file）。结果两者都进文件。

### 🟡 Level 2 · 原理

`2>&1` 的语义是"让 fd 2 复制 fd 1 **当前**的指向"，不是"永远跟着 fd 1"。重定向是从左到右依次执行的，所以顺序决定结果。

### 🟠 Level 3 · 工程实现

想把所有输出收进日志，必须写：

```bash
python agent.py > run.log 2>&1
```

在 Agent 系统里通常还要分离：`> out.log 2> err.log`，让业务输出和调试日志走不同通道，便于 trace 采集。

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划用于 Mini Agent Runtime 的工具输出采集：stdout 作为工具结果，stderr 作为诊断日志。

### 🔥 Level 5 · 追问

- `&> file` 是什么？（bash 简写，等价于 `> file 2>&1`）
- 管道里 stderr 默认会进管道吗？（不会，只有 stdout 进管道）
- 怎么让 stderr 也进管道？（`2>&1 | next_cmd`）
- 为什么日志分离重要？（结构化 trace 需要区分业务输出和诊断信息）

### ⚠️ 易错点

写反顺序，导致日志莫名其妙丢失——这个本人实际踩过，排查了半天。

### 🔗 相关知识

`文件描述符` · `日志采集` · `Observability` · `Pipeline`

---

## Q3：Linux 权限模型里，目录的 x 位到底是什么意思？

### 🟢 Level 1 · 30 秒回答

目录的 x 位是**搜索权/进入权**，不是"执行权"。有 r 没 x，能列出文件名但不能进入、不能访问文件元数据；有 x 没 r，能进入并访问已知路径的文件，但不能列出目录内容。

### 🟡 Level 2 · 原理

权限匹配按 user → group → other 顺序，**命中即止**。进程带 uid/gid，内核拿它和文件的属主/属组比对，取第一个匹配的那一组 rwx。root(uid 0) 绕过检查。

umask 决定新建文件的默认权限（通常 022 → 文件 644，目录 755）。

### 🟠 Level 3 · 工程实现

Agent 工具进程应以最小权限用户运行：

```bash
# 不要 chmod 777，而是改属主/属组
chown agent:agent /data/workspace
chmod 750 /data/workspace
```

容器里用 `USER` 指令指定非 root 用户，这是最直接的权限边界。

### 🔴 Level 4 · 项目实现

**尚未落地。** 计划在 Agent 工具沙箱里用非 root 用户 + 只读挂载工作目录。

### 🔥 Level 5 · 追问

- 为什么 `chmod 777` 不是解决方案？（拆掉安全边界，任何进程都能写）
- setuid 位是什么？（执行时以文件属主身份运行，是 privilege escalation 的来源）
- ACL 和传统 rwx 什么关系？（ACL 提供更细粒度控制，传统位是它的子集）
- 容器里的 root 和宿主机 root 一样吗？（有 user namespace 映射时不一样）

### ⚠️ 易错点

把目录的 x 理解成"可执行"，或者用 `chmod 777` 一把梭解决所有权限报错。

### 🔗 相关知识

`uid/gid` · `umask` · `容器安全` · `Tool 沙箱`
