# Engineering Problem：Git Bash 下 chmod 权限位不生效

> 本文件由同一代理撰写，ROLE 标签（如有）是视角标签，不是独立主体，不构成对同一代理其他产出的独立复核。

---

## Problem

在 Day 1 的 Shell 探针实验中，执行 `chmod 640 sample.txt` 后，`ls -l` 输出仍为 `-rw-r--r--`（644），期望的 `group` 可读、`other` 无权限没有出现。

---

## Environment

- **OS:** Windows 11
- **Shell:** Git Bash（`/usr/bin/sh` → GNU bash 5.3.15 Cygwin 版）
- **解释器:** Python 3.13.14（非 venv）
- **文件系统:** NTFS（通过 MSYS/Cygwin 层访问）
- **相关命令:** `chmod` / `ls -l`（Git Bash 自带 coreutils）

---

## Expected Behavior

```
chmod 640 sample.txt
ls -l sample.txt
# 期望: -rw-r-----  (user rw / group r / other ---)
```

---

## Actual Behavior

```
-rw-r--r-- 1 29914 197609 17 Dec  3 00:47 sample.txt
```

`chmod 755 tool.sh` **生效了**（`-rwxr-xr-x`），但 `chmod 640` 没有产生预期的 other 位清零。

---

## Investigation

**Hypothesis 1 — chmod 命令本身失败**
验证：`echo $?` = 0，命令成功退出。排除。

**Hypothesis 2 — 文件系统不支持 POSIX 权限位**
NTFS 用 ACL 模型，MSYS/Cygwin 层在模拟 POSIX 权限时只能做**有限映射**。实测：`chmod 755` 能切换 x 位，但更细的 group/other 区分被保留或规范化。**部分成立。**

**Hypothesis 3 — umask 覆盖了显式 chmod**
验证：显式 chmod 在 umask 之后执行，不应被覆盖；且同目录下 755 生效。排除。

---

## Root Cause

Windows NTFS 的 ACL 权限模型与 POSIX rwx 三位模型**不是一一对应**。Git Bash 通过 MSYS/Cygwin 兼容层把 POSIX 调用翻译为 Windows API，这个翻译对"可执行位"这类二元语义能较好映射（所以 755 生效），但对 `group=r / other=---` 这种细粒度区分无法完整表达，被规范化成 644。

**这不是代码 Bug，是开发机环境与目标环境（Linux 生产环境）的语义差异。**

---

## Solution

1. **不在 Git Bash 里做精确 POSIX 权限验证**——把权限位的正确性验证放到真实 Linux 环境或容器里。
2. **在实验脚本里显式标注该差异**，避免后来者误以为自己算错了 rwx 位。
3. **对 Agent 工具沙箱的启示**：权限边界必须在真实部署环境验证；本地开发机的 chmod 行为不能作为安全依据。

---

## Why This Solution?

因为问题不在"chmod 用法错了"，而在"环境不能表达该语义"。换命令、换参数都无法解决，只能换验证环境。识别这一点的关键是把"命令成功但结果不对"拆成：命令层 → 系统调用层 → 文件系统层，逐层验证。

---

## Trade-offs

**优点：**
- 避免在本地反复调试一个本质上不可复现的问题
- 把"环境差异"变成显式的工程知识，而不是个人经验

**缺点：**
- 本地无法完成权限相关的完整验证，需要额外的 Linux 环境
- 增加了一层"这个结果能否信任"的判断成本

---

## Benchmark

| 指标 | Before | After |
|------|--------|-------|
| 权限验证可信度 | 误以为本地结果可信 | 明确标注差异，只在 Linux 验证 |
| 排障耗时 | 约 10 分钟原地打转 | 定位后立即归档 |

> 本问题是语义差异，不涉及延迟/成功率/成本指标。

---

## Interview Question Generated

1. **为什么会出现这个问题？**
   NTFS 的 ACL 模型与 POSIX rwx 模型不是一一对应，MSYS/Cygwin 兼容层只能做有限映射。
2. **你是怎么定位的？**
   先验证退出码（命令层），再对比 755 生效而 640 不生效（模式层），最后定位到文件系统语义差异。
3. **为什么采用这个方案？**
   问题不在命令用法而在环境能力，换环境比换命令更根本。
4. **如果规模扩大 100 倍怎么办？**
   权限验证应该进 CI，在真实 Linux runner 上跑，而不是依赖任何开发者的本地 Shell。

---

## Lessons Learned

- "命令成功退出 ≠ 语义生效"。退出码只说明命令执行了，不说明结果符合预期。
- 开发环境与生产环境不一致时，差异本身就是要归档的工程知识。
- 这一条正好印证了 Day 1 的核心结论：**把猜测变成读数，并明确读数的适用边界。**

---

## Related Knowledge

- `01-foundation/linux/linux.md` §3.2 权限模型
- `09-interview/linux.md` Q3 目录 x 位
- `11-retrospective/daily/2026-12-03.md`
