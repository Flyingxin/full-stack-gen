# 后端工程规范套件（nestjs-backend）

**先判断必备 / 可选 → 选定 web 和/或 sys → 不完整需求必要时先提示 → 再落代码（原则章 + \*a）。**

> 用户没提到的可选能力默认不做。  
> **`web` 与 `sys` 二选一或都要，以用户为准**，不是默认必须有 web。  
> **全栈编排**：本端在 [`full-stack-gen`](../full-stack-gen/SKILL.md) 中**始终必选**；本地 **PostgreSQL + Redis** 经 Docker Desktop 拉起（见编排 `02-local-infra`），缺则先装再写库相关代码。

## 阅读顺序

| 顺序 | 文件 | 属性 | 主题 |
| :--: | ---- | ---- | ---- |
| 0 | [00-required-vs-optional.md](./00-required-vs-optional.md) | 总则 | 裁剪、**需求补全提示**、架构提醒 |
| 1 | [01-project-structure.md](./01-project-structure.md) | 必备 | 目录；web/sys 按需 |
| 2 | [02-architecture.md](./02-architecture.md) | 必备 | 分层与拓扑 |
| 3 | [03-dev-guide.md](./03-dev-guide.md) | 必备 | 环境与构建 |
| 4 / 4a | [04](./04-conventions.md) · [04a](./04a-core-implementation.md) | 必备 | 约定 + 实现 |
| 5 / 5a | [05](./05-auth.md) · [05a](./05a-sys-rbac-implementation.md) | 条件/可选 | 鉴权 · Sys RBAC |
| 6 | [06-module-and-naming.md](./06-module-and-naming.md) | 必备 | 命名 |
| 7 / 7a | [07](./07-realtime.md) · [07a](./07a-realtime-implementation.md) | 可选 | WS emitter |
| 8 / 8a | [08](./08-streaming-sse.md) · [08a](./08a-sse-implementation.md) | 可选 | SSE |
| 9 / 9a | [09](./09-feature-module.md) · [09a](./09a-oss-implementation.md) | 按需 | 业务模块 · OSS |
| 10 / 10a / 10b | [10](./10-queue-cron.md) · [10a](./10a-queue-implementation.md) · [10b](./10b-cron-implementation.md) | 可选 | Bull · **定时任务** |

## 核心原则

1. **未提及不做**；能力族点到一角且会半成品时 → **有必要才提示补全**（00），确认后再写代码。  
2. **API 表面**：只要 `web`、只要 `sys`、或两者都要 —— 看用户，不默认强造另一端。  
3. 必备实现靠 **04a**；可选靠对应 **\*a**。  
4. **本地开发必须局域网可访问**：`HOST=0.0.0.0` + `listen(port, host)`（见 03）。  
5. **本地 PG + Redis**：Docker Desktop + compose（见 03 与 full-stack-gen `02`）；缺则先装。  
6. **测试/生产镜像**：`backend/Dockerfile` + `Dockerfile_test`（见 03 与 full-stack-gen `04`），生成时落盘。  
7. 架构扩展与完整 RBAC/队列/SSE 等，先提醒/补全再改。

## 只靠 nestjs-backend 写成熟代码

| 范围 | 答案 |
| ---- | ---- |
| CRUD / 响应 / 异常 / 选定表面的 JWT | 能（04a 等） |
| Sys RBAC / WS / SSE / OSS / Bull / **定时任务** | 能（先 00 确认范围 → 对应 \*a / **10b**） |
