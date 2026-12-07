# 08 流式与长任务规范（SSE）（可选）

> **未提及生成进度、流式输出、可取消长任务 → 整章不落地。**  
> 引入前须提醒：多副本需粘滞或外置流状态。见 00。  
> **成熟实现**（含 `start`/`processing`/`end`）：[08a-sse-implementation.md](./08a-sse-implementation.md)。

## 目标

为 AI 生成、解析、批处理等「分钟级」任务提供标准交互：可启动、可订阅、可取消、可落库。

## 推荐协议：两段式

```text
1) POST /api/<feature>/stream          → 创建任务，返回 { taskId }
2) GET  /api/<feature>/stream/:taskId  → SSE 订阅进度与结果
3) PUT  /api/<feature>/:taskId/cancel  → 取消（可选）
```

| 步骤 | 要求 |
| ---- | ---- |
| 启动 | 鉴权、配额校验、持久化任务行、启动上游/worker |
| 订阅 | SSE；定期 `ping`；`@Keep()` 避免 JSON 包装 |
| 取消 | 通知上游；落库取消态；SSE 发终态后结束 |

## 事件约定

至少区分三类：

| 类型 | 示例名 | 前端行为 |
| ---- | ------ | -------- |
| 生命周期 | `task_started` | 记录 id，开始展示 |
| 进度 | `task_progress` / 领域进度事件 | 更新进度条与增量 UI |
| 终态 | `task_complete` / `task_cancelled` / `task_error` | 结束连接并渲染结果 |

规则：

- 终态有且仅有一种到达；到达后服务端关闭流。
- 进度事件可高频；完整快照可只在终态或分段完成事件给出。
- 事件名全局常量管理，前后端共享词表。

## 进程内流 vs 分布式

| 实现 | 适用 | 约束 |
| ---- | ---- | ---- |
| 内存 `Subject` / Map | 单实例、开发、小流量 | POST 与 GET **必须同一实例**（粘滞会话） |
| Redis Pub/Sub / Streams | 多副本 | 订阅可落任意实例 |
| 队列 + SSE 只读状态 | 重计算 | 状态机落库，SSE 只读库或旁路 |

**多副本未外置流状态 = 架构缺陷**，上线前必须二选一改造。

## 与上游服务协作

- 本仓负责：鉴权、会话、配额、SSE 翻译、结果落库
- 上游负责：算法 / 模型；通过 HTTP 流或回调返回
- 超时：网关与 Node 超时 > 任务 P99；反代关闭 buffering（如 `X-Accel-Buffering: no`）

## 落库最低字段

任务表建议包含：`id` `userId` `type` `status` `extra(json)` `createdAt` `updatedAt`  
`status`：`PENDING` `RUNNING` `SUCCESS` `FAILED` `CANCELLED`

## 配额与安全

- 启动时扣配额或占位，失败按规则回滚
- 订阅接口校验资源归属（不可订阅他人 taskId）
- 取消仅允许任务所有者或管理员

## 注意点

- SSE 不是 WS：单次请求单向推流，断线重连策略要单独设计（Last-Event-ID 或从 task 快照恢复）。
- 不要在 SSE 上再包一层 `AjaxResult`。
- 日志打印事件名与 taskId，禁止打印全文敏感内容。
