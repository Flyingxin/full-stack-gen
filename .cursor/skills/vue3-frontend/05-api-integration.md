# 05 接口联调与数据访问（必备）

> 对齐后端 skill「04 接口与代码约定」：**前后端共用同一套响应与错误语义**。  
> 前端实现落点：`src/utils/request.ts`、`src/api/*`、`src/enums/http.ts`。  
> SSE / WS 为**条件能力**：用户未提则不主动加（见 [00](./00-required-vs-optional.md)）。

## 目标

统一 HTTP 形态、业务码、鉴权头与错误处理，使联调可依赖稳定契约，避免「各说各话的状态码」。

---

## 1. 与后端契约对齐（冻结项）

与 nestjs-backend / 同系后端联调时，默认冻结如下（变更须双方确认并改文档）：

| 项         | 约定                                                                   |
| ---------- | ---------------------------------------------------------------------- |
| 全局前缀   | `/api/`（开发可经 Vite 代理）                                          |
| 字段命名   | **camelCase**                                                          |
| 成功业务码 | **`code === 200`**                                                     |
| 文案字段   | 优先 **`msg`**；前端兼容 `message`                                     |
| 时间       | 优先 ISO-8601；另有 unix 字段须标明单位                                |
| 客户端头   | `Authorization: Bearer <token>`；`client-type`（如 `pc`）              |
| 列表分页   | 优先 `{ rows, total }`（与 `code`/`msg` 同级展开时以后端包装规则为准） |

```json
{
  "code": 200,
  "msg": "ok",
  "data": {}
}
```

列表推荐：

```json
{ "code": 200, "msg": "ok", "rows": [], "total": 0 }
```

> **禁止**成功码 `0` 与 `200` 混用。本范式与本仓库拦截器均以 **200** 为准。

---

## 2. 两层状态模型（联调必读）

```text
① HTTP Status     → 传输 / 网关 / 框架层
② body.code       → 应用业务层（通常在 HTTP 2xx 的 JSON 里）
```

**判定顺序：**

1. 无 `response` → 网络 / 超时 / CORS
2. HTTP **非 2xx** → 按 §3 HTTP 表处理
3. HTTP **2xx** + JSON → 按 §4 `body.code` 表处理

### 与 Nest 系后端的特殊对齐

后端 Filter 可能出现：

| 现象                                           | 前端必须                                            |
| ---------------------------------------------- | --------------------------------------------------- |
| HTTP **200** 且 `body.code === 401`            | **按未登录处理**（清凭证 + 登录 UI），不能只看 HTTP |
| HTTP status &gt; 600 被改成 200，业务码在 body | 以 **`body.code`** 为准                             |
| SSE / 文件流                                   | 无统一 JSON 包装；走独立通道（§7）                  |

因此拦截器推荐逻辑：

```text
if (HTTP 2xx 且有 body.code):
  if code === 401 → 等同未登录
  if code === SUCCESS(200) → resolve
  if code === 特殊业务码 → 集中处理
  else → toast(msg) → reject

if (HTTP 非 2xx):
  → handleHttp(status) → reject
```

本仓库历史实现主要在 **HTTP 层**处理 401；对接 Nest 规范后端时，应**同时**识别 `body.code === 401`（可渐进补齐拦截器）。

---

## 3. HTTP 状态码规范

| HTTP | 语义                | 前端行为                        | 后端                       |
| ---- | ------------------- | ------------------------------- | -------------------------- |
| 2xx  | 传输成功            | 继续读 `body.code`              | 业务成败用 code            |
| 400  | 参数 / 校验失败     | Toast `msg`/`message`，reject   | 明确文案                   |
| 401  | 未登录 / Token 失效 | 清登录态 → 登录 UI → reject     | 与 body.code=401 语义一致  |
| 403  | 无权限 / 封禁       | Toast → 清态或只读策略 → reject | 与 401 区分                |
| 404  | 资源不存在          | 默认 Toast 或 `hideError`       | 勿用 404 表达校验失败      |
| 406  | 项目约定拒绝        | Toast 后端文案                  | 书面约定场景               |
| 429  | 限流                | Toast 稍后再试                  | 可带 Retry-After           |
| 5xx  | 服务异常            | 通用错误文案                    | 日志 + 可选 correlation id |

无响应：超时 / 断网 → 统一网络提示；超时时间写入枚举（示例 5 分钟）。

---

## 4. 业务码（body.code）规范

| code       | 含义                             | 前端                       | 后端              |
| ---------- | -------------------------------- | -------------------------- | ----------------- |
| **200**    | 成功                             | resolve 整包               | 成功必须 200      |
| **401**    | 未登录（可出现在 HTTP 200 体）   | 同 HTTP 401                | Nest 常见         |
| **10002**  | 权益不足 / 需开通（示例 BUYVIP） | Toast → reject；页可引支付 | 写入码表          |
| 其它非 200 | 业务失败                         | Toast → reject             | 稳定码 + 可读 msg |

扩展新码：写入双方文档 + 前端 `enums` + 必要时拦截器全局分支。  
页面 `catch` 仅处理少数特殊码二次 UI，避免重复 Toast。

---

## 5. 请求封装

- 单例 Axios（或等价）；`baseURL = VITE_BASE_API`
- 业务只调 `api/*` → `request.get/post/put/delete`
- api 层**不弹 UI**

### 请求头

| Header          | 值                                   |
| --------------- | ------------------------------------ |
| `Authorization` | `Bearer ` + 本地 token               |
| `client-type`   | 如 `pc`（可与后端约定 `client-ver`） |

禁止业务组件手写 Token。

### 静默

`hideError: true`（或项目约定字段）：抑制 Toast，仍 reject，供探测类请求。

### 模块模板

```ts
import request from '@/utils/request'

export const fetchFooList = (params: Record<string, unknown>) => {
  return request.get<Foo[]>('/foo', params)
}
```

按**模块**拆 `src/api/<module>.ts`；动词前缀 `fetch/create/update/delete`。

---

## 6. 鉴权联调

| 项      | 约定                                                                  |
| ------- | --------------------------------------------------------------------- |
| 存储    | 单一键如 `localStorage.token`                                         |
| 注入    | 仅拦截器                                                              |
| 失效    | HTTP 401 **或** body.code 401 → 清态 + 登录 UI                        |
| 登录 UI | 与架构一致：弹层 **或** 路由守卫，全仓一种                            |
| 管理端  | 若对接 `/api/sys/...`，权限不足用 403 / 业务码，前端勿与 401 混用文案 |

---

## 7. SSE / 流式（条件 · 详见 08/08a）

未提流式需求则不做。

| 通道                                  | 文档                                                                               |
| ------------------------------------- | ---------------------------------------------------------------------------------- |
| 普通 REST                             | 本章 §3/§4                                                                         |
| SSE（`start` / `processing` / `end`） | **[08](./08-streaming-sse.md) 原则 + [08a](./08a-sse-implementation.md) 成熟实现** |
| WS / 上传等                           | 待建对应 \* / \*a                                                                  |

要点：SSE 不走 Axios 包装；鉴权头自带；终态 abort。**要一次生成成熟代码必须按 08a，不能只靠本节摘要。**

---

## 8. 联调清单

### 后端保证

1. 成功：`code = 200` + 可读结构
2. 字段 camelCase；文案用 `msg`
3. 未登录语义清晰（HTTP 401 和/或 body.code 401）
4. 变更码表提前通知

### 前端保证

1. 先 HTTP 再 body.code；兼容 Nest「200+code=401」
2. 成功只认 200；特殊码进枚举
3. Toast 默认一次；`hideError` 不误伤
4. 问题单写明：HTTP 还是 body.code、path、响应原文

### 排错

```text
失败？
├─ Network HTTP 红 → §3
├─ HTTP 200 但 catch → 查 body.code（§4，含 401）
├─ 有时无 Toast → hideError / 重复 Message
└─ 真机失败 → host 0.0.0.0、代理、CORS（见 02）
```

---

## 9. 决策树

```text
需要后端数据？
├─ JSON CRUD → api/* + request
├─ 流式（已批准）→ SSE / Worker
├─ 实时（已批准）→ WS
└─ 上传 → 按后端 OSS/直传约定
```

---

## 10. AI / 开发检查清单

- [ ] 分清 HTTP 层 vs body.code 层
- [ ] 成功码 200；文案读 msg（兼容 message）
- [ ] 401：HTTP 与 body.code 均覆盖
- [ ] 新业务码已进 enums + 本文
- [ ] 流式未提需求则未擅自加依赖
- [ ] 局域网联调双方可达（02）

本仓路径对照见 [07-repo-examples.md](./07-repo-examples.md)。
