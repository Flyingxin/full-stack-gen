# 08a SSE 实现契约（可选）

> 用户提到流式 / 进度 / 长任务时落地。原则见 [08-streaming-sse.md](./08-streaming-sse.md)。  
> 必须配合 [04a](./04a-core-implementation.md) 的 `@Keep()`。  
> 若用户只说「加个 SSE」而未提取消/多副本/事件名：必要时按 00 提示是否采用 `start`/`processing`/`end`、取消接口与粘滞策略，确认后再写。

## 1. 事件词表（推荐冻结）

| event | 含义 | 次数 |
| ----- | ---- | ---- |
| `start` | 任务已受理，可带 `taskId` | 1 |
| `processing` | 进度/增量（可多次） | 0..n |
| `end` | 成功终态 | 与 error/cancelled 互斥 |
| `error` | 失败终态 | 互斥 |
| `cancelled` | 取消终态 | 互斥 |
| `ping` | 心跳（实现层，前端可忽略） | 周期 |

载荷约定：`data` 为 JSON 对象；前端以 `event` 名为准。

```ts
// MessageEvent 形状（Nest / 手动帧均可）
{ type: 'start' | 'processing' | 'end' | 'error' | 'cancelled' | 'ping', data: any }
```

## 2. 铁律

1. SSE 接口必须 `@Keep()`，禁止走 `AjaxResult`。  
2. 两段式优先：`POST` 创建 → `GET @Sse` 订阅（可晚连）。  
3. 进程内 `ReplaySubject` + `Map`：**多副本必须粘滞**，否则先提醒改 Redis/外置（见 00）。  
4. `headersSent` 后异常 Filter 不得再写 JSON（04a 已要求）。  
5. 反代关闭 buffering；超时 > 任务 P99。

## 3. 模式 A：`@Sse` + ReplaySubject（推荐）

```ts
// controller
@Post('stream')
@UseGuards(AuthGuard)
async start(@AuthUser() user: { id: number }, @Body() dto: StartDto) {
  return DataObj.create(await this.svc.start(user.id, dto)); // { taskId }
}

@Sse('stream/:taskId')
@Keep()
@UseGuards(AuthGuard)
subscribe(
  @Param('taskId') taskId: string,
  @AuthUser() user: { id: number },
): Observable<MessageEvent> {
  return this.svc.subscribe(user.id, taskId);
}

@Put(':taskId/cancel')
@UseGuards(AuthGuard)
cancel(@Param('taskId') taskId: string, @AuthUser() user: { id: number }) {
  return this.svc.cancel(user.id, taskId);
}
```

```ts
// service
private streams = new Map<string, ReplaySubject<MessageEvent>>();

private key(userId: number, taskId: string) {
  return `${userId}-${taskId}`;
}

async start(userId: number, dto: StartDto) {
  const taskId = randomUUID(); // 或落库后的自增 id
  const subject = new ReplaySubject<MessageEvent>();
  this.streams.set(this.key(userId, taskId), subject);

  // 心跳
  interval(5000)
    .pipe(
      takeWhile(() => !subject.closed),
      map(() => ({ type: 'ping', data: '' } as MessageEvent)),
      tap((m) => subject.next(m)),
    )
    .subscribe();

  subject.next({ type: 'start', data: { taskId } });

  // 异步干活（勿阻塞 start 返回）
  void this.run(userId, taskId, dto, subject);

  return { taskId };
}

subscribe(userId: number, taskId: string) {
  const subject = this.streams.get(this.key(userId, taskId));
  if (!subject) throw new NotFoundException('流不存在或已过期');
  return subject.asObservable();
}

private async run(
  userId: number,
  taskId: string,
  dto: StartDto,
  subject: ReplaySubject<MessageEvent>,
) {
  try {
    // …业务；多次：
    subject.next({ type: 'processing', data: { percent: 10, message: '…' } });
    // …
    subject.next({ type: 'end', data: { taskId, result: {} } });
    // 延迟 complete，方便晚连客户端从 ReplaySubject 回放
    setTimeout(() => {
      if (!subject.closed) subject.complete();
    }, 10 * 60_000);
  } catch (e) {
    subject.next({
      type: 'error',
      data: { message: e?.message || 'failed' },
    });
    subject.error(e);
  }
}

async cancel(userId: number, taskId: string) {
  const subject = this.streams.get(this.key(userId, taskId));
  // 可选：中断上游 interrupt(taskId)
  if (subject && !subject.closed) {
    subject.next({ type: 'cancelled', data: { taskId } });
    subject.complete();
  }
}
```

定时清理已 `closed` 的 Map 项（如每 5 分钟扫一次）。

## 4. 模式 B：单请求 `@Res()` 手写帧

适用于「创建即推、不需晚连」：

```ts
@Post('generate/stream')
@Keep()
@UseGuards(AuthGuard)
async generate(@Res() res: Response, /* ... */) {
  res.set({
    'Cache-Control': 'private, no-cache, no-store, must-revalidate, max-age=0, no-transform',
    Connection: 'keep-alive',
    'Content-Type': 'text/event-stream',
  });
  res.flushHeaders();

  const subject = await this.svc.openStream(/* ... */);
  const write = (msg: MessageEvent) => {
    if (msg.type) res.write(`event: ${msg.type}\n`);
    if (msg.id) res.write(`id: ${msg.id}\n`);
    res.write(
      `data: ${typeof msg.data === 'object' ? JSON.stringify(msg.data) : msg.data}\n\n`,
    );
  };

  subject.subscribe({
    next: write,
    complete: () => res.end(),
    error: () => res.end(),
  });

  res.on('close', () => {
    subject.next({ type: 'cancelled', data: '' }); // 或 aborted
    res.end();
  });
}
```

## 5. 上游 HTTP 流桥接（可选）

```ts
const subject = new ReplaySubject<MessageEvent>();
const response = await firstValueFrom(
  this.http.post(url, body, {
    responseType: 'stream',
    timeout: 20 * 60 * 1e3,
  }),
);
const stream = response.data as Readable;
// 按行解析 data: ... → subject.next({ type, data })
stream.on('end', () => subject.complete());
stream.on('error', (err) => subject.error(err));
return subject;
```

取消：把上游 `taskId` 写入任务 `extra`，cancel 时调 `/interrupt/:taskId`。

## 6. 成熟度自检

- [ ] 所有 SSE 路由有 `@Keep()`
- [ ] 事件含 `start` / `processing` / `end`（及错误/取消）
- [ ] 有 `ping` 或等价保活
- [ ] 订阅校验资源归属（不能订别人的 taskId）
- [ ] 多副本策略已确认（粘滞或外置）
- [ ] 未把 SSE 响应再包成 AjaxResult
