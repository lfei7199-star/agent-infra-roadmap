# Roadmap

> 一份路线图不是"要学什么的清单"，而是"每一阶段结束时应拿出什么可验证产物"的契约。
> 没有产物的阶段不算完成。

---

## Phase 0 · Repository Setup 🟢

**目标：** 建立长期可维护的求职操作系统，而不是普通笔记仓库。

**产出物：**

- [x] v1.0 目录骨架（00 ~ 11）
- [x] README / CHANGELOG / LICENSE / .gitignore
- [x] 知识笔记、八股、工程问题、每日/每周复盘四类模板就位
- [x] Git Commit 规范与知识状态图例

**完成标志：** 任何一个学习周期都能找到自己该落到哪个目录。

---

## Phase 1 · Foundation 🟡

**目标：** 建立能支撑后续所有实验的最小工程环境，把"环境"从玄学变成可复现的东西。

**关键主题：** Python · Git · Linux · HTTP · Network · SQL

**Day 1 — Python + Git + Linux 最小工程环境 🟡**

- [x] Python 解释器与虚拟环境（venv / uv）
- [x] 依赖声明与复现（pyproject.toml / requirements.txt）
- [x] Git 最小工作流与 commit 规范
- [x] Linux Shell 文件操作、权限、管道、进程
- [x] 三份最小可运行代码实验
- [x] 三份 Level 1–5 八股
- [ ] 本人复跑实验并复核知识状态 ← **待办**

**后续 Day（待排）：**

- [ ] HTTP：请求/响应模型、状态码、连接复用
- [ ] Network：DNS / TCP / 三次握手 / 长连接
- [ ] SQL：基础查询、索引、事务、Explain

**阶段产出物：** 一套可复现的本地开发环境 + 6 个基础知识点的笔记与实验。

---

## Phase 2 · LLM ⚪

**目标：** 理解模型能力边界，知道什么该交给模型、什么不该。

**关键主题：** llm-basic · transformer · inference · embedding · prompt · rag · function-calling · context-engineering

**阶段产出物：** 可运行的推理/embedding/RAG 最小实验，以及"成本-延迟-质量"的第一次实测数据。

---

## Phase 3 · Agent ⚪

**目标：** 把 LLM 变成一个能调用工具、能记忆、能规划的执行体。

**关键主题：** agent-loop · tool-calling · memory · planning · workflow · multi-agent · mcp

**阶段产出物：** Mini Agent Runtime 的 Agent Loop 与 Tool Calling 骨架。

---

## Phase 4 · Agent Runtime ⚪

**目标：** 从"能跑"到"能被依赖"——这是本仓库的主战场。

**关键主题：** architecture · execution-engine · state-management · context-manager · tool-manager · scheduler · concurrency · retry · timeout · fault-tolerance

**阶段产出物：** 并发执行、重试、超时、状态持久化的可测实现，附 Benchmark 与 Failure Cases。

---

## Phase 5 · Backend ⚪

**目标：** 把 Agent 包成能对外提供服务的工程系统。

**关键主题：** fastapi · pydantic · postgres · redis · async · message-queue · api-design · authentication

**阶段产出物：** 一个可部署的 Agent API 服务，含数据模型与鉴权。

---

## Phase 6 · Infrastructure ⚪

**目标：** 让系统能被部署、被扩容、被隔离。

**关键主题：** docker · kubernetes · deployment · load-balancing · distributed-system · cloud

**阶段产出物：** 容器化部署清单 + 一次真实的扩容/故障演练记录。

---

## Phase 7 · Observability ⚪

**目标：** 让每一次 Agent 执行都可被追问"刚才到底发生了什么"。

**关键主题：** logging · metrics · tracing · opentelemetry · debugging

**阶段产出物：** Trace / Metrics / Log 三件套接入，以及一个真实 Bug 的定位档案。

---

## Phase 8 · Evaluation ⚪

**目标：** 把"感觉变好了"变成"数据变好了"。

**关键主题：** agent-evaluation · rag-evaluation · benchmark · experiment · cost-analysis

**阶段产出物：** 评测集 + 可复现实验脚本 + 延迟/成本/成功率报告。

---

## Phase 9 · Interview ⚪

**目标：** 从"会做"到"能在 30 秒内讲清楚为什么这么做"。

**关键主题：** 11 份面试文档，覆盖 Python / Linux / 网络 / 数据库 / 后端 / LLM / RAG / Agent / Agent Runtime / 分布式 / 系统设计

**阶段产出物：** 面试覆盖矩阵全绿（理论 / 代码 / 项目 / 八股 / System Design 五维）。

---

## Phase 10 · Projects ⚪

**目标：** 形成可被招聘方验证的工程作品集。

**项目：** Mini Agent Runtime · ICT Research Agent · Agent Evaluation Platform

**阶段产出物：** 每个项目都有 Architecture / Technical Decisions / Benchmark / Failure Cases / Trade-offs / Future Work 六件套。

---

## 阶段完成判据（通用）

一个 Phase 只有同时满足以下条件才算 🟢：

1. 该阶段所有知识点的笔记已按 14 项模板写完
2. 每个重要知识点有可运行代码实验
3. 有对应的八股条目（Level 1–5）
4. 至少一次真实 Git Commit
5. 知识状态表已由本人复核，不虚标
6. 有每日/每周复盘记录
