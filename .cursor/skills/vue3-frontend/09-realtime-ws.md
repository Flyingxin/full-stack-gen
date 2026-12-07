# 09 WebSocket 实时（可选 · 原则）

> **未提及**扫码等待、站内信实时、Socket 推送 → **整章不落地、不写相关代码**。  
> 成熟实现：[09a-realtime-ws-implementation.md](./09a-realtime-ws-implementation.md)。  
> 后端对齐：nestjs-backend `07` / `07a`（网关 + emitter；API 默认不建 Gateway）。

## 目标

前端连 **WS 网关**（`VITE_WS_API`），按房间/scene 收事件；业务 HTTP 只负责发码、落库、emit。

## 何时用 WS vs SSE

| 需求                   | 选择           |
| ---------------------- | -------------- |
| 扫码登录结果、多端推送 | **WS**（本章） |
| 单次请求内进度/生成流  | SSE（08/08a）  |

## 铁律

1. 事件名、emit 名进常量；禁止业务硬编码散落。
2. 组件卸载必须 `disconnect` / `close`。
3. 成功/失败同一结果事件时，用载荷区分（有 token vs 有 message）。
4. 不信任客户端自报 userId；房间键由服务端 scene 约定。
5. 密钥、完整隐私字段不进事件载荷。

## 落点

| 层     | 路径                                         |
| ------ | -------------------------------------------- |
| 常量   | `src/const/ws.ts`                            |
| 客户端 | `src/utils/ws.ts` 或 `hooks/useSocket.ts`    |
| 业务   | 如扫码：`components/Login/LoginQR` 只调 hook |

## 环境

| KEY           | 说明                                     |
| ------------- | ---------------------------------------- |
| `VITE_WS_API` | 网关地址（如 `wss://…`）；未做 WS 可不配 |
