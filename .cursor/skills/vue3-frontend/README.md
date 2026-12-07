# 前端工程规范套件（ Vue 3 范式）

**先判断必备 / 可选 → 必要时提示补全 → 再落代码。**

> 用户没提到的可选能力默认不做。  
> **按需（未涉及不写代码）：** WebSocket、上传/OSS、登录与会话、支付/VIP、富文本/TipTap；SSE 同理。见 [00](./00-required-vs-optional.md)。  
> 思路对齐后端 skill：`nestjs-backend`。业务细节不是正文重点；本仓路径见 07。

## 阅读顺序

|   顺序   | 文件                                                                           | 属性 | 主题                                 |
| :------: | ------------------------------------------------------------------------------ | ---- | ------------------------------------ |
|    0     | [00-required-vs-optional.md](./00-required-vs-optional.md)                     | 总则 | 裁剪、需求补全提示、架构提醒         |
|    1     | [01-architecture.md](./01-architecture.md)                                     | 必备 | 分层、目录、路由、状态、主题前置     |
|    2     | [02-dev-guide.md](./02-dev-guide.md)                                           | 必备 | env / 局域网 / 脚本 / Docker         |
|    3     | [03-conventions.md](./03-conventions.md)                                       | 必备 | 编码与 Lint                          |
|    4     | [04-module-patterns.md](./04-module-patterns.md)                               | 必备 | 模块切片与两种 components            |
|    5     | [05-api-integration.md](./05-api-integration.md)                               | 必备 | **接口联调**：HTTP + body.code、鉴权 |
|    6     | [06-theme-tokens.md](./06-theme-tokens.md)                                     | 必备 | 主题 token；TW 主力 + CSS 变量为源   |
|    7     | [07-repo-examples.md](./07-repo-examples.md)                                   | 可选 | 本仓库路径对照                       |
|  8 / 8a  | [08](./08-streaming-sse.md) · [08a](./08a-sse-implementation.md)               | 按需 | SSE                                  |
|  9 / 9a  | [09](./09-realtime-ws.md) · [09a](./09a-realtime-ws-implementation.md)         | 按需 | WebSocket                            |
| 10 / 10a | [10](./10-upload-oss.md) · [10a](./10a-upload-oss-implementation.md)           | 按需 | 上传 / OSS                           |
| 11 / 11a | [11](./11-auth-session.md) · [11a](./11a-auth-session-implementation.md)       | 按需 | 登录与会话                           |
| 12 / 12a | [12](./12-pay-vip.md) · [12a](./12a-pay-vip-implementation.md)                 | 按需 | 支付 / VIP                           |
| 13 / 13a | [13](./13-richtext-editor.md) · [13a](./13a-richtext-editor-implementation.md) | 按需 | TipTap / Markdown                    |

Agent 入口：编排 skill [`full-stack-gen`](../full-stack-gen/SKILL.md)（选型 + Docker/PG/Redis）；总入口 [`.cursor/AGENTS.md`](../../AGENTS.md)。

## 核心原则

1. **未提及不做**；点到能力族却会半成品时 → 有必要才提示（00）。
2. **开发必须局域网可访问**：`vite --host 0.0.0.0`（02）。
3. **联调冻结**：成功 `code=200`、优先 `msg`、Bearer + `client-type`；兼容 Nest「HTTP 200 + body.code 401」（05）。
4. **主题**：架构阶段或用户要改主题色时贴 **配色表单**（06）；未填项自适应，整表跳过则 EP 默认。
5. **测试 / 生产 Docker 分离**：`Dockerfile_test` + `Dockerfile`（02）。
6. **按需 = 原则 + \*a，点名才生成代码**：08 ～ 13（SSE/WS/上传/登录/支付/编辑器）；未提一律不写。

## 范式栈（默认）

| 层          | 选型                                       |
| ----------- | ------------------------------------------ |
| 框架        | Vue 3 + `<script setup>` + TypeScript      |
| 构建        | Vite；`env/` 三环境                        |
| 路由 / 状态 | Vue Router 模块化；Pinia                   |
| UI          | Element Plus + Tailwind（颜色走 CSS 变量） |
| HTTP        | Axios 单例；成功码 200                     |
| 流式        | SSE / Worker（可选，与 JSON 分离）         |

## 维护原则

1. 改契约先改 05，再改拦截器与后端文档。
2. 举例与代码冲突时，更新 07，并以代码为准修举例。
3. 不写密钥进文档。
4. 后端表结构 / OpenAPI 另册；联调语义以 05 与后端 04 对齐。
