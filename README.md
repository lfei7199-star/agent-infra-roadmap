# Agent Infra Roadmap

从零构建 Agent Runtime / Agent Platform / AI Infrastructure 能力。

这是我的 Agent Infra Engineering Roadmap + Knowledge Base + Interview Bank + Engineering Portfolio。

目标不是单纯学习 AI，而是通过持续的：

学习 → 实验 → 工程实现 → Benchmark → 复盘 → 面试

在较短时间内建立能够进入真实 AI / Agent 工程岗位的能力。

---

## 🎯 Target Roles

**优先目标：**

- Agent Runtime Engineer
- Agent Platform Engineer
- Agent Application Engineer
- AI Backend Engineer
- AI Infrastructure Engineer
- AI Solution Engineer
- AI Technical Product

**长期方向：**

Agent Runtime → Agent Platform → AI Infrastructure → AI Systems

---

## 🧠 Core Stack

**Programming** — Python / SQL / Bash

**Backend** — FastAPI / Pydantic / PostgreSQL / Redis / AsyncIO

**LLM** — Transformer / LLM Inference / Embedding / RAG / Function Calling / Context Engineering

**Agent** — Agent Loop / Tool Calling / Memory / Planning / Workflow / Multi-Agent / MCP

**Agent Runtime** — Execution Engine / State Management / Context Management / Tool Orchestration / Scheduler / Concurrency / Retry / Timeout / Fault Tolerance

**Infrastructure** — Docker / Kubernetes / Distributed Systems / Load Balancing / Message Queue / Cloud Deployment

**Observability** — Logging / Metrics / Tracing / OpenTelemetry

**Evaluation** — Agent Evaluation / RAG Evaluation / Benchmark / Latency / Cost / Reliability

---

## 🚀 Projects

### 1. Mini Agent Runtime

**目标：** 构建一个最小可运行 Agent Runtime。

**核心能力：** Agent Loop / Tool Calling / Context Management / State Management / Retry / Timeout / Async Execution / Logging

**Status:** 🟡 In Progress

### 2. ICT Research Agent

**目标：** 构建面向 ICT / AI 行业研究的 Agent 系统。

**能力：** Web Research / RAG / Tool Calling / Data Analysis / Report Generation / Multi-step Reasoning

**Status:** ⚪ Planned

### 3. Agent Evaluation Platform

**目标：** 构建 Agent Evaluation / Observability 平台。

**能力：** Trace / Metrics / Evaluation Dataset / Task Success Rate / Latency / Token Cost / Failure Analysis

**Status:** ⚪ Planned

---

## 📚 Knowledge Base

知识按照以下层级组织：

```
Foundation
    ↓
LLM
    ↓
Agent
    ↓
Agent Runtime
    ↓
Backend
    ↓
Infrastructure
    ↓
Observability
    ↓
Evaluation
```

分层约定：**01～08 是知识与技术能力，09 是面试知识，10 是真正工程资产，11 是复盘。** 以后不会乱。

> 📖 **术语底座**：[`00-roadmap/glossary.md`](00-roadmap/glossary.md) —— Day 1 全部概念与指令的字典。遇到不懂的词先查这里。

---

## 🧠 Interview Bank

所有面试知识沉淀在 `09-interview/`。每个知识点包含：

1. 一句话回答
2. 基础解释
3. 深入原理
4. 工程实现
5. 常见追问
6. 项目中的实际应用
7. 易错点
8. 延伸知识

目标：不只是背答案，而是能够从原理 → 工程 → 项目完整回答。

---

## 📊 Engineering Philosophy

每个工程问题都必须回答：

- **Why?** 为什么需要？
- **What?** 解决什么问题？
- **How?** 如何实现？
- **Trade-off?** 有什么代价？
- **Failure?** 失败怎么办？
- **Scale?** 规模扩大以后怎么办？

---

## 📈 Progress

| Phase | Topic | Status |
|-------|-------|--------|
| 0 | Repository Setup | 🟢 |
| 1 | Foundation | 🟡 |
| 2 | LLM | ⚪ |
| 3 | Agent | ⚪ |
| 4 | Agent Runtime | ⚪ |
| 5 | Backend | ⚪ |
| 6 | Infrastructure | ⚪ |
| 7 | Observability | ⚪ |
| 8 | Evaluation | ⚪ |
| 9 | Interview | ⚪ |
| 10 | Projects | ⚪ |

> Phase 1 标记 🟡：Day 1 的知识笔记与代码实验已就位，但尚未经本人复核与复跑。状态基线见 [`00-roadmap/progress.md`](00-roadmap/progress.md)。

---

## 🔥 Rules

- **Rule 1** 不学习没有产出。
- **Rule 2** 每个重要知识点必须有代码实验。
- **Rule 3** 每个重要技术必须能够回答：为什么？
- **Rule 4** 每个项目必须记录 Architecture / Technical Decisions / Benchmark / Failure Cases / Trade-offs / Future Work。
- **Rule 5** 每个学习周期必须产生 Git Commit。
- **Rule 6** 优先解决真实工程问题，而不是无限学习新框架。

---

## 🎯 Final Goal

最终形成：

```
Knowledge + Engineering + Projects + Benchmark + Interview + GitHub
```

形成一套能够被招聘方验证的 Agent Infra Engineering Portfolio。

**Current Mission**

```
Build → Measure → Debug → Explain → Document → Ship
```
