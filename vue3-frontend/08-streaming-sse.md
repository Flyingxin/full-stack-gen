# 08 流式 SSE（可选 · 原则）

> **未提及**生成进度、流式输出、可取消长任务 → **整章不落地**。  
> 引入前按 [00](./00-required-vs-optional.md) 确认：事件名、两段式还是单请求、是否取消、是否 Worker。  
> **成熟前端实现（可照抄）：** [08a-sse-implementation.md](./08a-sse-implementation.md)。  
> 后端对齐：nestjs-backend `08` / `08a`（`start` / `processing` / `end`）。

## 目标

前端能对长任务：**启动 → 订阅 → 按事件更新 UI → 终态收尾 → 可取消**，且不经 Axios JSON 包装通道。

## 与普通请求的边界

|          | Axios `request`（05） | SSE（本章）                                |
| -------- | --------------------- | ------------------------------------------ |
| 响应     | `{ code, msg, data }` | `text/event-stream` 事件帧                 |
| 成功判断 | `code === 200`        | 事件流正常打开 + 业务终态事件              |
| 鉴权     | 拦截器                | **自行**带 `Authorization` / `client-type` |
| 取消     | 少用                  | **必须** `AbortSignal`                     |

## 推荐协议：两段式

```text
1) POST /api/<feature>/stream           → { taskId }（走 request，有 code）
2) GET  /api/<feature>/stream/:taskId   → SSE 订阅
3) PUT  /api/<feature>/:taskId/cancel   → 取消（可选，走 request）
```

单请求「创建即推」也可，见 08a 模式 B；默认优先两段式（可晚连、可取消）。

## 事件词表（与后端冻结）

| event        | 含义                | 次数                    | 前端                    |
| ------------ | ------------------- | ----------------------- | ----------------------- |
| `start`      | 已受理，可带 taskId | 1                       | 记 id、开 UI            |
| `processing` | 进度/增量（可多次） | 0..n                    | 更新进度/拼接文本       |
| `end`        | 成功终态            | 与 error/cancelled 互斥 | 收尾、关流              |
| `error`      | 失败终态            | 互斥                    | Toast/错误态、关流      |
| `cancelled`  | 取消终态            | 互斥                    | 关流                    |
| `ping`       | 心跳                | 周期                    | **忽略**，不驱动业务 UI |

> 若后端误发 `process`，前端实现应 **兼容为 `processing`**（见 08a）。  
> 历史业务若用 `think`/`content`/`done`，属项目特例，新对接 Nest 规范优先本表。

规则：

1. 终态有且仅有一种；收到后 abort 并清理。
2. `data` 优先 JSON；解析失败则当字符串。
3. 事件名用常量，禁止魔法字符串散落。

## 落点

| 层       | 路径                                           |
| -------- | ---------------------------------------------- |
| 常量     | `src/const/sse.ts` 或 `src/enums/sse.ts`       |
| 传输     | `src/utils/sse.ts`（fetch-event-source 等）    |
| Hook     | `src/hooks/useSseTask.ts`（08a 契约）          |
| API path | `src/api/<feature>.ts` 提供 path / 启动 / 取消 |

## 注意点

- 不要用 Axios 拦截器消费 SSE。
- 反代需关闭 buffering；超时与后端一致。
- 组件卸载必须 abort。
- 多副本粘滞是**后端**问题；前端只保证正确带 cookie/token 与同一 taskId。
