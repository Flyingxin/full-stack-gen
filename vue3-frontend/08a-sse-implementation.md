# 08a SSE 前端实现契约（可选）

> 用户要求流式 / 进度 / `start`·`processing`·`end` 时落地。原则见 [08](./08-streaming-sse.md)。  
> 请求成功码、Token 头见 [05](./05-api-integration.md)。  
> 对齐后端 nestjs-backend **08a**；本文件提供**可直接生成代码的成熟契约**。

## 0. 何时用本章

| 用户说法                                    | 动作                                        |
| ------------------------------------------- | ------------------------------------------- |
| 「加个 SSE / 流式进度 / start process end」 | 按 00 确认词表与是否两段式 → **按本文生成** |
| 未提流式                                    | 不建 hook、不引 fetch-event-source 新用法   |

AI 仅有 05 原则段、**没有**本文时：只能写到「能连上」的半成品，**不足以**交付成熟任务流。有本文则可按模板落文件。

---

## 1. 事件常量（冻结）

```ts
// src/const/sse.ts  （或 enums/sse.ts）
export const SseEvent = {
  Start: 'start',
  Processing: 'processing',
  End: 'end',
  Error: 'error',
  Cancelled: 'cancelled',
  Ping: 'ping'
} as const

export type SseEventName = (typeof SseEvent)[keyof typeof SseEvent]

/** 兼容后端误发 process */
export function normalizeSseEvent(raw: string): SseEventName | string {
  if (raw === 'process') return SseEvent.Processing
  return raw
}
```

载荷：`event` 帧的 `data` 为 JSON 对象（推荐）或纯文本。

```ts
export type SseHandlers<TStart = unknown, TProcessing = unknown, TEnd = unknown> = {
  onStart?: (data: TStart) => void
  onProcessing?: (data: TProcessing) => void
  onEnd?: (data: TEnd) => void
  onError?: (data: unknown) => void
  onCancelled?: (data: unknown) => void
  /** 传输层失败（HTTP/网络），非业务 error 事件 */
  onTransportError?: (err: unknown) => void
}
```

---

## 2. 铁律

1. **不走** Axios 业务拦截器消费流；用 `fetch` + `@microsoft/fetch-event-source`（或项目已有封装）。
2. Header 必带：`Authorization: Bearer ${token}`、`client-type: pc`（与 05 一致）。
3. 每个订阅一个 `AbortController`；`onEnd` / `onError` / `onCancelled` / 卸载时 `abort()`。
4. `ping` 忽略；只处理词表内业务事件。
5. 收到终态后**禁止**再写业务 UI；先 abort 再收尾。
6. POST 启动走 `request`（有 `code===200`）；GET 订阅走 SSE。

---

## 3. 传输工具（可扩现有 `utils/sse.ts`）

```ts
// src/utils/sse-client.ts
import { fetchEventSource, EventStreamContentType } from '@microsoft/fetch-event-source'

export type SseMessage = { event?: string; data: string; id?: string }

export function openSseStream(options: {
  path: string // 已含 query；不要重复 base
  signal: AbortSignal
  onMessage: (msg: SseMessage) => void
  onOpen?: () => void
  onFatal?: (err: unknown) => void
}) {
  const base = import.meta.env.VITE_BASE_API
  const token = localStorage.getItem('token') || ''

  return fetchEventSource(`${base}${options.path}`, {
    method: 'GET',
    headers: {
      Authorization: `Bearer ${token}`,
      'client-type': 'pc',
      Accept: EventStreamContentType
    },
    signal: options.signal,
    openWhenHidden: false,
    async onopen(res) {
      if (res.ok) {
        options.onOpen?.()
        return
      }
      // 401：交给业务清登录（可与 loginStore 联动）
      throw new Error(`SSE_HTTP_${res.status}`)
    },
    onmessage(ev) {
      options.onMessage({
        event: ev.event || undefined,
        data: ev.data,
        id: ev.id
      })
    },
    onerror(err) {
      options.onFatal?.(err)
      throw err // 停止自动重试；若需重试在 hook 层显式做
    }
  })
}

export function parseSseData<T = unknown>(raw: string): T | string {
  if (raw === '' || raw == null) return raw
  try {
    return JSON.parse(raw) as T
  } catch {
    return raw
  }
}
```

---

## 4. 成熟 Hook：`useSseTask`（模式 A · 两段式 · 推荐）

```ts
// src/hooks/useSseTask.ts
import { onBeforeUnmount, ref, shallowRef } from 'vue'
import request from '@/utils/request'
import { openSseStream, parseSseData } from '@/utils/sse-client'
import { SseEvent, normalizeSseEvent, type SseHandlers } from '@/const/sse'

type StartResult = { taskId: string }

export function useSseTask() {
  const taskId = ref<string | null>(null)
  const status = ref<'idle' | 'starting' | 'streaming' | 'ended' | 'error' | 'cancelled'>('idle')
  const lastError = shallowRef<unknown>(null)

  let abort: AbortController | null = null

  const stop = () => {
    abort?.abort()
    abort = null
  }

  const dispatch = (eventName: string, rawData: string, handlers: SseHandlers) => {
    const event = normalizeSseEvent(eventName)
    if (event === SseEvent.Ping) return

    const data = parseSseData(rawData)

    switch (event) {
      case SseEvent.Start:
        handlers.onStart?.(data)
        break
      case SseEvent.Processing:
        handlers.onProcessing?.(data)
        break
      case SseEvent.End:
        status.value = 'ended'
        handlers.onEnd?.(data)
        stop()
        break
      case SseEvent.Error:
        status.value = 'error'
        lastError.value = data
        handlers.onError?.(data)
        stop()
        break
      case SseEvent.Cancelled:
        status.value = 'cancelled'
        handlers.onCancelled?.(data)
        stop()
        break
      default:
        // 未知事件：可打日志，勿当终态
        console.warn('[sse] unknown event', event, data)
    }
  }

  /**
   * 两段式：POST 创建 + GET 订阅
   * @param startPath 如 /foo/stream
   * @param subscribePath 工厂 (id) => `/foo/stream/${id}`
   */
  const run = async <TBody extends Record<string, unknown>>(options: {
    startPath: string
    body: TBody
    subscribePath: (id: string) => string
    cancelPath?: (id: string) => string
    handlers: SseHandlers
  }) => {
    stop()
    lastError.value = null
    status.value = 'starting'

    try {
      const res = await request.post<StartResult>(options.startPath, options.body)
      // request 已保证 code===200；按项目 ResultData 取 data
      const id = (res as any).data?.taskId ?? (res as any).taskId
      if (!id) throw new Error('missing taskId')
      taskId.value = String(id)
    } catch (e) {
      status.value = 'error'
      lastError.value = e
      options.handlers.onTransportError?.(e)
      return
    }

    status.value = 'streaming'
    abort = new AbortController()

    try {
      await openSseStream({
        path: options.subscribePath(taskId.value!),
        signal: abort.signal,
        onMessage: (msg) => {
          const name = msg.event || SseEvent.Processing
          dispatch(name, msg.data, options.handlers)
        },
        onFatal: (err) => {
          if ((err as any)?.name === 'AbortError') return
          status.value = 'error'
          lastError.value = err
          options.handlers.onTransportError?.(err)
        }
      })
    } catch (e: any) {
      if (e?.name === 'AbortError') return
      status.value = 'error'
      lastError.value = e
      options.handlers.onTransportError?.(e)
    }
  }

  const cancel = async (cancelPath?: (id: string) => string) => {
    const id = taskId.value
    if (!id) {
      stop()
      return
    }
    try {
      if (cancelPath) {
        await request.put(cancelPath(id), {})
      }
    } finally {
      // 以后端 cancelled 事件为准；若无事件则本地收尾
      stop()
      if (status.value === 'streaming' || status.value === 'starting') {
        status.value = 'cancelled'
      }
    }
  }

  onBeforeUnmount(() => stop())

  return { taskId, status, lastError, run, cancel, stop }
}
```

### 页面用法示例

```ts
const { run, cancel, status } = useSseTask()

const startJob = () =>
  run({
    startPath: '/demo/stream',
    body: { prompt: '…' },
    subscribePath: (id) => `/demo/stream/${id}`,
    cancelPath: (id) => `/demo/${id}/cancel`,
    handlers: {
      onStart: (d) => {
        /* 初始化进度 */
      },
      onProcessing: (d) => {
        /* 更新 percent / 追加文本 */
      },
      onEnd: (d) => {
        /* 展示结果 */
      },
      onError: (d) => {
        /* ElMessage 或表单错误 */
      },
      onTransportError: () => {
        /* 网络/HTTP */
      }
    }
  })
```

对应 `api`：

```ts
// src/api/demo.ts
export const startDemoStream = (data: Record<string, unknown>) => request.post<{ taskId: string }>('/demo/stream', data)

export const demoSubscribePath = (taskId: string) => `/demo/stream/${taskId}`
export const demoCancelPath = (taskId: string) => `/demo/${taskId}/cancel`
```

---

## 5. 模式 B：单请求 SSE（创建即推）

无独立 `taskId`、不能晚连时：

```ts
// openSseStream 改为 POST + body（fetch-event-source 支持 method/body）
await fetchEventSource(`${base}${path}`, {
  method: 'POST',
  headers: {
    Authorization: `Bearer ${token}`,
    'client-type': 'pc',
    'Content-Type': 'application/json',
    Accept: EventStreamContentType
  },
  body: JSON.stringify(payload),
  signal,
  onmessage: (ev) => dispatch(ev.event || '', ev.data, handlers)
  // …
})
```

仍必须处理 `start` / `processing` / `end`（及 error/cancelled）。

---

## 6. 与本仓历史代码关系

| 现有                        | 说明                                                                                              |
| --------------------------- | ------------------------------------------------------------------------------------------------- |
| `utils/sse.ts` `seeService` | 可用作传输层，建议演进为 `openSseStream`（补 client-type、致命/可重试策略）                       |
| `hooks/useSSERequest.ts`    | 面向 raw reader + `done` 事件；**新 Nest 词表任务优先用 `useSseTask`**，勿在业务里复制 while-read |

存量 `think`/`done` 流可保留旧 hook；**新需求**默认 08a。

---

## 7. 成熟度自检（AI 交付前勾选）

- [ ] 常量词表含 `start` / `processing` / `end`（及 error/cancelled/ping）
- [ ] 兼容 `process` → `processing`
- [ ] POST 走 request；GET SSE 自带 Bearer + client-type
- [ ] AbortController；卸载 abort
- [ ] 终态互斥收尾，ping 不驱动 UI
- [ ] 未用 Axios 解析 SSE 体
- [ ] 页面只传 handlers，不复制解析样板
- [ ] 可选 cancel API

---

## 8. 推及其他功能模块的规范写法（类推）

与 nestjs-backend 相同：**原则章 + 实现章（\*a）**。

| 能力              | 属性                   | 原则 / 实现                                                                    |
| ----------------- | ---------------------- | ------------------------------------------------------------------------------ |
| SSE               | **按需**               | 08 / **08a（本文）**                                                           |
| WebSocket         | **按需**；未提不写代码 | [09](./09-realtime-ws.md) / [09a](./09a-realtime-ws-implementation.md)         |
| 上传 / OSS        | **按需**；未提不写代码 | [10](./10-upload-oss.md) / [10a](./10a-upload-oss-implementation.md)           |
| 登录与会话        | **按需**；未提不写代码 | [11](./11-auth-session.md) / [11a](./11a-auth-session-implementation.md)       |
| 支付 / VIP        | **按需**；未提不写代码 | [12](./12-pay-vip.md) / [12a](./12a-pay-vip-implementation.md)                 |
| TipTap / Markdown | **按需**；未提不写代码 | [13](./13-richtext-editor.md) / [13a](./13a-richtext-editor-implementation.md) |

规则：

1. **按需能力：用户没涉及 → 不生成任何相关代码**（见 00）。
2. **只有原则、没有 \*a → 不得声称可一次生成成熟模块代码。**
3. 用户点名且缺 \*a 时：提示补契约，或确认后按最小集写。
4. 新增 \*a 须含：词表/状态机、铁律、可粘贴模板、落点路径、自检清单。
