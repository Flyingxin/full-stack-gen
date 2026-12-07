# 10a 队列实现契约（可选）

> 用户提到异步任务、重试、削峰时落地。原则见 [10-queue-cron.md](./10-queue-cron.md)。  
> 引入前须提醒：新增 Bull Redis；可选独立 `apps/queue` 进程。  
> 若只说「丢到队列里」：必要时提示是否需要独立消费进程、失败重试/幂等、Board；确认范围后再实现。

## 1. 配置与开关

```env
BULL_REDIS_HOST=
BULL_REDIS_PORT=
BULL_REDIS_DB=
ENABLE_QUEUE=true          # 是否挂载 Processor 消费
ENABLE_QUEUE_UI=false      # Bull Board
```

```ts
static enableQueue() { return !!process.env.ENABLE_QUEUE; }
static enableQueueUi() { return !!process.env.ENABLE_QUEUE_UI; }
```

## 2. 常量

```ts
export const TASK_QUEUE = {
  NAME: 'myapp',                    // 队列名，稳定
  SEND_NOTIFY: 'notify.send',       // job 名 domain.action
  // …
};
export const TASK_QUEUE_NAMES = [TASK_QUEUE.NAME];
```

新增 Job：**同时**加常量 + producer `add` + `@Process` 消费者。

## 3. SharedModule 注册（有队列需求时）

```ts
BullModule.forRootAsync({
  useFactory: (config: ConfigService) => ({
    redis: config.get('bullRedis'), // { host, port, db }
    limiter: { duration: 1000, max: 100 },
  }),
  inject: [ConfigService],
}),
...TASK_QUEUE_NAMES.map((name) => BullModule.registerQueue({ name })),
```

导出 `BullModule`，业务可 `@InjectQueue(TASK_QUEUE.NAME)`。

## 4. Producer

```ts
constructor(
  @InjectQueue(TASK_QUEUE.NAME) private readonly queue: Queue,
) {}

await this.queue.add(TASK_QUEUE.SEND_NOTIFY, { id: entityId });
// 延迟
await this.queue.add(TASK_QUEUE.SEND_NOTIFY, { id }, { delay: 2000 });
```

载荷只传 id；worker 再读库。

## 5. Consumer

```ts
@Processor(TASK_QUEUE.NAME)
export class NotifyProcessor {
  @Process(TASK_QUEUE.SEND_NOTIFY)
  async handle(job: Job<{ id: number }>) {
    // 幂等处理
    await job.log('done');
  }

  @Process({ name: TASK_QUEUE.SEND_NOTIFY, concurrency: 1 })
  async exclusive(job: Job) { /* … */ }
}
```

`apps/queue` 中仅当 `enableQueue()` 为真时 providers 注册 Processor：

```ts
const providers = UtilsService.enableQueue()
  ? [NotifyProcessor, QueueUIProvider]
  : []; // 或仅 UI
```

all-in-one：

```ts
if (UtilsService.enableQueue()) modules.push(QueueModule);
```

可选：`ProcessWhen(() => enableQueue(), name)` 条件装饰器，避免未启用时挂处理器。

## 6. Bull Board（可选）

```ts
@Injectable()
export class QueueUIProvider {
  static serverAdapter;
  constructor(@InjectQueue(TASK_QUEUE.NAME) queue: Queue) {
    QueueUIProvider.serverAdapter = new ExpressAdapter();
    createBullBoard({
      queues: [new BullAdapter(queue)],
      serverAdapter: QueueUIProvider.serverAdapter,
    });
  }
}

// module.configure
if (UtilsService.enableQueueUi()) {
  adapter.setBasePath('/sys/queues');
  consumer.apply(adapter.getRouter()).forRoutes('/sys/queues');
}
```

生产必须加访问控制，禁止公网裸奔。

## 7. 成熟度自检

- [ ] Job 名常量 + add + Process 三件套齐全
- [ ] 幂等；失败可观测（log/告警）
- [ ] ENABLE_QUEUE 门控；未触发需求时无 Bull 依赖也可
- [ ] Redis 与缓存分离
- [ ] UI 有鉴权或仅内网
