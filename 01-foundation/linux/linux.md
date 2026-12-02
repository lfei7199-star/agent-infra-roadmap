# Linux Shell 最小工程环境

> 状态：🟡 学习中（笔记已就位，待本人复跑实验）
> Day 1 · 2026-12-03

---

## 1. 一句话理解

Shell 是一个把"文本命令"翻译成"进程 + 文件操作"的解释器；它提供的管道、重定向、权限、信号四件事，正是 Agent Tool Calling 最早的实践范本。

---

## 2. 为什么需要？

Agent Infra 的日常：

- 部署、日志排查、进程管理全在命令行完成
- Tool Calling 的本质是"让模型安全地执行一个受控命令"——不理解 Shell 的边界，就设计不出安全的工具沙箱
- 超时控制靠信号，日志采集靠 stdout/stderr 重定向，容器隔离靠 namespace/cgroup——这些概念都从 Shell 起步

**不解决的代价：** 你能写代码，但系统出问题时只能干看；设计工具调用时不知道安全边界在哪。

---

## 3. 核心原理

### 3.1 一切皆文件，路径是统一命名空间

普通文件、目录、设备、`/proc` 下的进程信息，都用同一套路径语法和系统调用操作。

**推论：** `cat /proc/<pid>/status` 能读进程状态，`echo x > /dev/null` 能丢弃输出——它们和读写普通文件是同一个接口。

### 3.2 权限模型：三段 rwx + uid/gid

```
-rwxr-xr--  1  owner  group  ...
  ↑↑↑ ↑↑↑ ↑↑↑
  user group other
  rwx  r-x  r--
```

- 进程有自己的 uid/gid，访问文件时按 user → group → other 顺序匹配，**命中即止**
- `root`（uid 0）绕过常规权限检查
- 目录的 `x` 位是"能否进入/搜索"，不是"能否执行"

**危险点：** `chmod 777` 解决权限问题等于拆掉安全边界。正确做法是改属主/属组或加 ACL。

### 3.3 管道与重定向：本质是文件描述符

每个进程启动时拿到三个 fd：

| fd | 名称 | 默认指向 |
|----|------|----------|
| 0 | stdin | 键盘 |
| 1 | stdout | 终端 |
| 2 | stderr | 终端 |

- `>` / `>>` 重定向 stdout
- `2>` 重定向 stderr
- `|` 把上一个进程的 stdout 连到下一个进程的 stdin（内核里是一个 pipe 缓冲区）

**关键认知：** `2>&1` 的含义是"让 fd 2 指向 fd 1 当前指向的地方"。顺序敏感——`2>&1 > file` 和 `> file 2>&1` 结果完全不同。

### 3.4 进程与信号

- `fork` 创建子进程，`exec` 替换可执行映像，`wait` 回收
- Shell 每执行一条外部命令就 fork 一个子进程
- 信号是进程间异步通知：`SIGTERM`(15) 请求退出，`SIGKILL`(9) 强制杀死，`SIGINT`(2) 来自 Ctrl+C

**Agent 关联：** 工具的 timeout 最终落到"发 SIGTERM，等一会儿，再发 SIGKILL"。不理解这一步就写不出正确的超时清理逻辑。

---

## 4. 工作机制

```
用户输入命令
   ↓ shell 解析（分词、通配符展开、变量替换、重定向解析）
fork 子进程
   ↓ 子进程 exec 目标程序
   设置 fd 0/1/2（重定向 / 管道）
   ↓
系统调用读写文件、访问 /proc
   ↓
退出码 $? 返回给 shell（0 = 成功，非 0 = 失败）
   ↓
shell 根据 && / || 决定下一步
```

---

## 5. 最小代码实验

见 [`examples/shell_probe.sh`](examples/shell_probe.sh)。

```bash
bash examples/shell_probe.sh
```

脚本演示：文件操作 / 权限位 / 管道 / 重定向 / 退出码 / 进程信息。

**要回答的问题：**

1. `ls -l` 输出的第一个字段（如 `-rwxr-xr-x`）每一位的含义？
2. `cmd 2>&1 > out.log` 和 `cmd > out.log 2>&1` 的错误信息分别去哪了？
3. `pipeline` 里 `pipefail` 不开的话，`a | b` 的退出码取谁的？

---

## 6. Agent Infra 中的应用

- **Tool Calling 沙箱边界**：工具执行子进程时，权限就是安全边界。用最小权限用户运行工具，而不是 root
- **日志与 Trace**：stdout/stderr 分离让 Agent 能区分"业务输出"和"调试日志"；`2>&1` 合并顺序搞错会导致日志丢失
- **超时与取消**：Tool timeout 的正确实现是 SIGTERM → 等待 → SIGKILL，而不是直接 kill -9（不给清理机会）
- **进程隔离**：Agent 工具作为独立子进程运行，天然获得依赖隔离——这是 Python 环境隔离之外的第二道防线
- **可观测性**：`/proc/<pid>/status` 是进程级 metrics 的原始数据源

---

## 7. 工程问题

### Problem

一个 Agent 工具调用脚本设置 10 秒超时，超时后进程仍在后台跑，累积几百个僵尸进程。

### Analysis

三个假设：

1. 只发了 SIGTERM，但工具进程捕获信号后没退出（做了清理但卡住）
2. 子进程 fork 了孙进程，父进程死了但孙进程成孤儿
3. 父进程没有 `wait` 回收，子进程退出后变成 zombie

### Solution

```bash
# 正确的超时清理：SIGTERM → 等待 → SIGKILL → wait 回收
timeout -s TERM 10s python tool.py || {
    # 兜底：强杀进程组（负号表示进程组）
    kill -KILL -$PID 2>/dev/null
    wait $PID 2>/dev/null
}
```

关键：**杀进程组而不是单进程**（负 PID），否则孙进程逃逸。

### Trade-off

| 方案 | 优点 | 代价 |
|------|------|------|
| SIGTERM + 等待 | 给清理机会，优雅 | 恶意/卡死进程不响应，需要兜底 |
| 直接 SIGKILL | 立即生效 | 无法清理临时文件，可能留脏状态 |
| 进程组清理 | 不留孤儿 | 实现复杂，需要 `setsid` 配合 |

---

## 8. 常见八股

**Q1：`chmod 755` 里的数字怎么算的？**
r=4, w=2, x=1，三段相加。755 = user(rwx=7) / group(r-x=5) / other(r-x=5)。

**Q2：`> file` 和 `>> file` 区别？**
前者覆盖，后者追加。两者都在 shell 层创建/截断文件，不经过目标程序。

**Q3：`2>&1 > file` 会发生什么？**
先让 stderr 指向"当前 stdout 指向的地方"（终端），再把 stdout 重定向到 file。结果：错误仍在终端，正常输出进文件。**顺序敏感。**

**Q4：`&&` 和 `||` 的判定依据？**
上一个命令的退出码 `$?`。0 为真。`cmd1 && cmd2` 在 cmd1 成功时执行 cmd2；`||` 相反。

**Q5：SIGTERM 和 SIGKILL 的区别？**
SIGTERM(15) 可被捕获、忽略，给进程清理机会；SIGKILL(9) 不可逆、不可捕获，内核直接回收。超时应该先 TERM 再 KILL。

---

## 9. 高频追问

- 为什么目录的 x 位是"搜索权"而不是"执行权"？
- `|` 管道是内存拷贝还是零拷贝？（内核 pipe 缓冲区，有拷贝）
- 为什么 `pipefail` 重要？（默认只看最后一个命令的退出码，前面的失败会被吞）
- 子进程退出后 zombie 是怎么产生的？（父进程没调用 wait 回收）
- 如何在 Shell 里拿到上一条命令的退出码？（`$?`）
- 容器和虚拟机的隔离层级差别？（容器共享内核，namespace/cgroup 隔离；虚拟机隔离到内核）

---

## 10. 面试回答

**30 秒版本**

> Shell 的核心就是四件事：文件、权限、fd 重定向、信号。一切皆文件让 `/proc` 可读；权限是 uid/gid 匹配 rwx，命中即止；管道和重定向本质是改 fd 0/1/2；进程超时是 SIGTERM → 等待 → SIGKILL 的序列。这四件事直接对应 Agent Tool Calling 的沙箱边界、日志采集和超时清理。

**2 分钟版本**

> 我按四个支柱理解 Shell。
>
> 第一是一切皆文件，路径是统一命名空间，`/proc/<pid>/` 能读进程状态，这意味着可观测性的原始数据在操作系统层就是文件接口。
>
> 第二是权限模型：进程带 uid/gid，访问文件时按 user → group → other 顺序匹配，命中即止。目录的 x 位是搜索权。这决定了 Agent 工具进程必须以最小权限运行，`chmod 777` 不是解决方案而是拆掉边界。
>
> 第三是 fd：每个进程有 stdin/stdout/stderr 三个描述符，`>` 和 `|` 都是改这些 fd 的指向。`2>&1` 的顺序敏感——这个我实际踩过，日志莫名其妙丢失就是顺序写反了。
>
> 第四是信号：超时不是简单 kill，而是 TERM 给清理机会、等待、再 KILL 兜底，而且要杀进程组避免孤儿进程。这直接对应 Agent Runtime 里 Tool timeout 的实现。

**深挖版本**

> 往工程上说，Shell 的这些抽象是 Agent 工具隔离设计的原型。
>
> 一个工具调用就是一次 `fork + exec + fd 重定向 + 信号管理 + wait 回收`。如果工具进程 fork 了孙进程而你只杀父进程，就会留孤儿——这就是为什么超时清理必须杀进程组（负 PID），并用 `setsid` 让工具成为新会话 leader。
>
> 再往上一层，容器不过是这个模型的加强版：namespace 隔离了 PID/网络/挂载视图，cgroup 限制了资源用量，但本质上还是共享内核的进程。所以 Agent 工具的隔离可以分三级：函数调用（最轻，无隔离）→ 子进程（轻量隔离，靠权限和信号）→ 容器（强隔离，有资源配额）。选型取决于工具的可信度和延迟要求。
>
> 我实际踩过的坑是 `2>&1 > file` 写反，导致 stderr 留在终端、stdout 进文件，排查了半天。这类"顺序敏感"的细节正是八股和实战的差距。

---

## 11. 我的项目

暂无。计划首次用于 `10-projects/mini-agent-runtime/` 的工具执行沙箱：

- 工具作为子进程启动，用 `setsid` 建独立进程组
- 超时用 SIGTERM → grace period → SIGKILL 进程组
- stdout/stderr 分离采集，接入 logging

> 状态：⚪ 尚未落地。

---

## 12. 易错点

- ❌ `chmod 777` 解决权限问题（拆掉安全边界）
- ❌ `2>&1 > file` 顺序写反
- ❌ 超时直接 `kill -9` 单进程，留下孙进程和 zombie
- ❌ 管道里不开 `pipefail`，吞掉前置命令的失败
- ❌ 以为目录的 x 位是"可执行"
- ❌ 在 Windows 上照抄 Linux 命令（本仓库的 shell 实验在 Git Bash 下跑，行为有差异）

---

## 13. 延伸学习

- Linux namespace 与 cgroup（容器的底层）
- `strace` / `ltrace`（系统调用追踪）
- `setsid` 与进程组
- shellcheck（脚本静态检查）
- POSIX 信号语义

---

## 14. References

- The Linux Programming Interface（TLPI）
- GNU Bash 手册：https://www.gnu.org/software/bash/manual/
- Linux man-pages：https://man7.org/linux/man-pages/
- `timeout` 命令文档：https://www.gnu.org/software/coreutils/manual/
