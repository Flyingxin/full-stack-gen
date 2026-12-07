# 10 队列与定时任务规范（可选）

> **未提及异步任务、重试削峰、定时调度 → 整章不落地；不要预建 `apps/queue` 或 Bull 依赖。**  
> 引入前须提醒：新增 Redis（建议与缓存分离）及可选独立消费进程。见 00。  
> **Bull 成熟实现**：[10a-queue-implementation.md](./10a-queue-implementation.md)。  
> **定时任务成熟实现**：[10b-cron-implementation.md](./10b-cron-implementation.md)（动态 SysJob 优先，代码 `@Cron` 次选）。

## 目标

统一异步任务的命名、部署、幂等与可运维性，避免「有常量无消费者」或定时逻辑散落。

## 队列基线

| 项 | 规范 |
| -- | ---- |
| 组件 | Bull / BullMQ + Redis |
| 独立 Redis | `BULL_REDIS_*`，与缓存分离 |
| 队列名 | 短、稳定、产品级（一个主业务队列或按域拆分） |
| Job 名 | `domain.action` 点分小写 |
| 消费者 | `apps/queue` 或 feature 内 `*.processor.ts`（需在 QueueModule 注册） |
| UI | 可选 Bull Board；路径稳定；生产加访问控制 |

开关：`ENABLE_QUEUE`、`ENABLE_QUEUE_UI`。

## Job 设计规则

1. **载荷最小化**：传 id，不传巨型正文；worker 再读库。  
2. **幂等**：同一业务键重复投递结果一致（唯一约束 / 状态机）。  
3. **重试**：可重试错误与不可重试错误分开；设置 attempts 与 backoff。  
4. **超时**：显式 timeout；长任务拆子任务或改 SSE。  
5. **可观测**：失败写库或打结构化日志；关键域接告警 Webhook。  

### 生产 / 消费清单

新增 Job 必须同时合并：

- 生产方（Service `queue.add`）
- `@Process` 消费者
- 常量名
- （可选）死信处理与监控

禁止只加常量或只加生产。

## 定时任务

细节与可粘贴契约见 **[10b](./10b-cron-implementation.md)**。

### 推荐：管理端动态任务（方案 A）

- 表：`sys_job` / `sys_job_log`
- Bull 队列（如 `admin:job:bull`）+ `invokeTarget` 白名单反射调用
- 权限：`monitor:job:*`
- 适合运营可调频率、启停、日志、手工触发

### 次选：代码内 `@Cron` / `CronWhen`（方案 B）

仅用于工程级固定任务；须 `ScheduleModule` + `ENABLE_SCHEDULE`。  
业务改频率应走方案 A，避免发版改 cron。

## 与 HTTP / SSE 的分工

| 工作 | 放置 |
| ---- | ---- |
| 用户等待中的进度 | SSE |
| 可后台完成的衍生工作 | 队列 |
| 到点批处理 | 动态定时 → 投递队列（定时器尽量只负责触发） |

定时器里直接跑重逻辑会导致重叠执行；标准模式是 **cron 只 enqueue**。

## Cmd 应用

`apps/cmd` 用于：

- 数据修复  
- 一次性回填  
- 本地运维脚本  

不替代常驻 queue 进程。

## 部署注意

- all-in-one 开队列适合联调；生产高负载拆独立 `queue` 副本。  
- 多消费者时所有 handler 必须幂等。  
- 变更 Job 名需兼容旧名或清空队列，防止毒消息。  

## 注意点

- Redis 故障时要有降级策略（拒绝写入 or 熔断），不要无限阻塞请求线程。  
- 队列 UI 勿对公网裸奔。  
- 在规范落地项目中维护「Job 注册表」，与模块注册表同样对待。
