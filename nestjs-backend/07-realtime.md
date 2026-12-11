# 07 实时推送规范（可选）

> **未提及扫码等待、站内信实时推送、WS 等 → 整章不落地。**  
> 引入前须提醒：需外部 WS 网关 + Redis emitter，本仓默认不建 Gateway。见 00。  
> **成熟实现**：[07a-realtime-implementation.md](./07a-realtime-implementation.md)。

## 目标

规定「谁持有长连接、谁只发事件」，避免每个业务仓各自实现 Socket.IO Server 导致连接分裂。

## 默认架构：外部网关 + Emitter

```text
客户端  ←──WebSocket──→  WS 网关（独立服务）
                              ↑
                     Redis (socket.io-emitter / adapter)
                              ↑
                     业务 API 进程（本仓）
```

| 组件 | 职责 |
| ---- | ---- |
| 业务 API | 鉴权、业务、签发 token、**emit 事件** |
| WS 网关 | 维持连接、房间、鉴权握手、向客户端推送 |
| Redis | 网关与 API 之间的事件总线 |

**默认不在业务 Nest 应用内建 `@WebSocketGateway`**，除非项目明确「网关与 API 同仓」并写进架构决策。

## 何时用 WS vs SSE vs 队列

| 需求 | 选择 |
| ---- | ---- |
| 多端推送、扫码等待、站内信实时到达 | WS 网关 |
| 单次请求内的服务端推流（进度、生成） | SSE（见 08） |
| 可延后、需重试的工作 | 队列（见 10） |

## 事件契约

1. 事件名进入全局常量文件，禁止业务里硬编码散落字符串。  
2. 载荷版本化：重大变更加 `version` 或新事件名。  
3. 登录类事件必须含：用户公开信息 + token + 过期；失败含可展示 `msg`。  
4. 文档中写清：房间键 / scene / userId 的对应关系。

## 配置

| KEY 模式 | 用途 |
| -------- | ---- |
| `SOCKET_IO_EMITTER_REDIS_*` | API 侧 emitter |
| 网关侧 Redis | 必须与 emitter 指向同一逻辑集群 |

## 安全

- 网关握手校验 token 或短时 ticket，不信任客户端自报 userId。
- scene / state 存 Redis 并设 TTL，一次性消费。
- 不在事件中推送密钥、完整身份证等敏感字段。

## 注意点

- 联调清单：API 是否 emit成功 → Redis 是否通 → 网关是否入对房间 → 客户端是否监听正确事件名。
- 水平扩展时网关用 Redis adapter；API 无状态 emit 即可。
- 不要用 WS 替代普通 CRUD；连接是稀缺资源。
