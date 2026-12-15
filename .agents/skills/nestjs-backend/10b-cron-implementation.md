# 10b 定时任务实现契约（可选）

> 用户提到定时、每天/定点、crontab、调度、后台「定时任务管理」时落地。  
> 原则见 [10-queue-cron.md](./10-queue-cron.md)。队列异步见 [10a](./10a-queue-implementation.md)（可与定时并存，职责不同）。  
> **依赖**：Bull Redis；动态任务通常还要 **sys** 管理端。引入前按 00 做架构/补全提示。

## 0. 选型（先确认再写）

| 方案 | 何时用 | 依赖 |
| ---- | ------ | ---- |
| **A. 动态 SysJob（推荐）** | 运营要改 cron、启停、看日志、手工触发 | `sys` + Bull + `sys_job` 表 |
| **B. 代码 `@Cron` / `CronWhen`** | 工程级固定任务、不需运营改频率 | `@nestjs/schedule` + `ENABLE_SCHEDULE` |

用户只说「加个定时」→ 必要时提示：要不要后台可配？要不要日志/手工执行？选 A 还是 B？确认前不改代码。

标准模式：**定时器只负责触发，重逻辑 `queue.add` 或调用已有 Service**（避免 cron 里跑超长任务导致重叠）。

---

## 1. 方案 A：动态 SysJob（成熟主路径）

### 1.1 环境与队列

```env
BULL_REDIS_HOST=
BULL_REDIS_PORT=
BULL_REDIS_DB=
# 管理端与权限按 05a；无 sys 则不要选方案 A
```

```ts
// 独立队列名，勿与业务 TASK_QUEUE 混用
export const JOB_BULL_KEY = 'admin:job:bull';
```

`JobModule`：`BullModule.registerQueue({ name: JOB_BULL_KEY })` + `JobService` + `JobConsumer` + Controller。

### 1.2 表字段（概念）

| 字段 | 说明 |
| ---- | ---- |
| `cronExpression` | Bull cron 表达式 |
| `invokeTarget` | `ServiceClassName.methodName(arg1, true)` |
| `status` | `'0'` 启用 / 停用 |
| `concurrent` | `'1'` await 执行（失败可记日志）；`'0'` 不等待 |
| `misfirePolicy` |  misfire：立即补 / 补一次 / 放弃 |

日志表：`sys_job_log`（执行结果、耗时、异常信息）。

### 1.3 可调度 Service（业务侧）

```ts
// apps/web/src/foo/foo.job.ts（或 sys 内纯管理任务）
@Injectable()
export class FooJobService {
  constructor(private readonly foo: FooService) {}

  /** 后台配置：FooJobService.runDaily('prod') */
  async runDaily(tag: string) {
    await this.foo.doWork(tag); // 或 this.queue.add(...)
  }
}
```

Module：`providers` + **`exports: [FooJobService]`**。  
消费进程必须能 `ModuleRef.get` 到该类 → 常用 **all-in-one = Web + Sys**，或 Sys 显式 import 含 Job 的模块。

### 1.4 白名单登记（必做）

```ts
// JobService.ico —— 仅登记允许被反射调用的类
ico = {
  [FooJobService.name]: FooJobService,
  // …
};
```

未登记 → 禁止执行。`invokeTarget` 里的类名必须是 **`Class.name`**。

### 1.5 调度生命周期

```text
onModuleInit
  → 清理该队列 repeatable / 按 misfire 处理 failed
  → 加载 status=启用 的任务
  → queue.add(job, { jobId, repeat: { cron }, removeOnComplete: true })

到点 → JobConsumer @Process
  → 解析 invokeTarget → ModuleRef.get → method(...args)
  → 写 sys_job_log
```

管理 API（前缀示例 `/api/sys/monitor/job`）：增删改、启停、执行一次、日志查询；权限 `monitor:job:*`。

### 1.6 invokeTarget 约定

```text
VipJobService.refreshQuota(1, true)
```

- 参数解析需限制为可信管理员配置；新项目优先 **JSON 参数** 代替 `eval`（本仓历史实现若用 eval，迁移时改为安全解析）。  
- 创建/更新时校验格式与白名单。

### 1.7 方案 A 自检

- [ ] `*JobService` 已 exports，且写入 `ico`
- [ ] 跑 Consumer 的进程能注入到目标 Service
- [ ] `BULL_REDIS_*` 可用；多 sys 实例勿重复野蛮 `initJob` 互清
- [ ] 要可靠失败日志时 `concurrent = '1'`
- [ ] 权限码与菜单已配（完整后台时）
- [ ] 未与业务 `TASK_QUEUE` 队列名混淆

---

## 2. 方案 B：代码内 Schedule（固定任务）

### 2.1 环境

```env
ENABLE_SCHEDULE=true
```

```ts
static enableSchedule() {
  return !!process.env.ENABLE_SCHEDULE;
}
```

### 2.2 模块注册

```ts
@Module({
  imports: UtilsService.enableSchedule() ? [ScheduleModule.forRoot()] : [],
  providers: UtilsService.enableSchedule() ? [FooScheduleService] : [],
})
export class FooFeatureModule {}
```

### 2.3 任务类

```ts
@Injectable()
export class FooScheduleService {
  @CronWhen(() => UtilsService.enableSchedule(), '0 0 2 * * *')
  async nightly() {
    // 轻量触发；重逻辑 enqueue
  }
}
```

`CronWhen(enabled, expression)`：仅在 `enabled()` 为真时挂上 `@Cron`（装饰时求值）。  
无运营改频率需求时用 B；否则用 A。

### 2.4 方案 B 自检

- [ ] 已 `ScheduleModule.forRoot()`（只开开关不够）
- [ ] `ENABLE_SCHEDULE` 门控 imports/providers
- [ ] 无运营后台改 cron 的预期，或已说明需发版

---

## 3. 与队列、SSE 的边界

| 场景 | 放置 |
| ---- | ---- |
| 到点批处理 | 定时（A/B）→ 最好再 `queue.add` |
| 用户点击触发的后台活 | 仅 10a 队列 |
| 用户等待进度 | SSE（08a），不是 cron |

---

## 4. 需求补全提示（示例）

```text
【需求补全提示】
你提到：加定时任务
可选完善：
  1) 后台可配置 cron / 启停 / 日志 / 手工执行（方案 A SysJob，需 sys + Redis）
  2) 代码写死 cron，仅开关 ENABLE_SCHEDULE（方案 B）
  3) 到点后是否丢进 Bull 做重逻辑与重试
请选 A 完整动态 / B 最小代码 cron / 自定义…
确认前不改代码。
```
