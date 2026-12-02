# Engineering Problems

> 遇到任何真正的 Bug，不要直接修完就算。建档，让它变成面试资产。

---

## 模板

新建文件：`YYYY-MM-DD-<slug>.md`

```markdown
# Engineering Problem：<一句话标题>

## Problem
发生了什么？

## Environment
- OS:
- Python:
- Framework:
- Database:
- Deployment:

## Expected Behavior
...

## Actual Behavior
...

## Investigation
### Hypothesis 1
...
### Hypothesis 2
...
### Hypothesis 3
...

## Root Cause
...

## Solution
...

## Why This Solution?
...

## Trade-offs
优点：
- ...
缺点：
- ...

## Benchmark
Before:
- Latency:
- Success Rate:
- Error Rate:
- Cost:
After:
- Latency:
- Success Rate:
- Error Rate:
- Cost:

## Interview Question Generated
1. 为什么会出现这个问题？
2. 你是怎么定位的？
3. 为什么采用这个方案？
4. 有没有其他方案？
5. 如果规模扩大 100 倍怎么办？

## Lessons Learned
...

## Related Knowledge
- ...
```

---

## 已有档案

| 日期 | 问题 | 关联知识 |
|------|------|----------|
| 2026-12-03 | [Git Bash 下 chmod 权限位不生效](2026-12-03-chmod-git-bash.md) | Linux 权限模型 / 开发-生产环境差异 |

---

## 纪律

- 即使问题"已解决"，档案也不删——它记录的是"为什么这个结论是对的"。
- 即使后来发现当时判断错了，档案也不删——它记录的是"某结论为什么是错的"。
- Benchmark 没有数字就写"不适用 + 原因"，不要编。
