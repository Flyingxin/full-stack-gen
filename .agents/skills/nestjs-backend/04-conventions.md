# 04 接口与代码约定（必备）

> 凡暴露 HTTP API，均遵守本章。与是否启用 Redis/sys/队列无关。  
> **可落地的类实现、抛错写法、拦截器/Filter 原文级契约**见 [04a-core-implementation.md](./04a-core-implementation.md)。  
> 写代码时：04 定规则，04a 照着实现。

## 目标

统一 HTTP 形态、校验、响应包装与异常，使前端与其它后端服务可依赖稳定契约。

## URL 与方法

| 规则 | 说明 |
| ---- | ---- |
| 全局前缀 | `/api/` |
| 管理端前缀 | `/api/sys/...` |
| 资源命名 | 小写 kebab 或小写名词复数，全项目统一一种 |
| 方法语义 | GET 读；POST 创建/动作；PUT 幂等更新；PATCH 部分更新（选用）；DELETE 删除 |

动作型接口（非纯资源）可用动词路径，但同一模块内风格一致，例如 `/:id/cancel`、`/:id/publish`。

## 请求约定

- JSON：`Content-Type: application/json`
- 字段：**camelCase**
- 时间：对外优先 ISO-8601 UTC（`...Z`）；若另有 unix 秒级字段，文档标明单位
- 客户端元数据头（建议）：`client-ver`、`client-type`
- 全局 `ValidationPipe`：`whitelist: true`、`transform: true`
- 防重复提交：全局 Guard（写操作可按需跳过）

## 统一响应

推荐结构：

```json
{
  "code": 200,
  "msg": "ok",
  "data": {}
}
```

| 字段 | 规范 |
| ---- | ---- |
| `code` | 成功固定 **200**；错误为业务码 |
| `msg` | 人类可读；成功拦截器默认 `'ok'`（不用 `message`） |
| 载荷 | 见下方包装规则；列表优先 `{ rows, total }` |

### 包装规则（与实现强绑定）

1. 基本类型 / 数组 / `@WrapData()` → `{ data: ... }`
2. 普通对象 **可枚举 key ≤ 2** → 字段展开到与 `code`/`msg` 同级（故 `{ rows, total }`、`DataObj` 可用）
3. 对象 key **> 2** → 再包一层 `{ data }`
4. `@Keep()` → 不包装

列表分页推荐（本规范默认 **A**）：

**A. rows/total**（推荐）

```json
{ "code": 200, "msg": "ok", "rows": [], "total": 0 }
```

**B. DataObj 单资源**

```json
{ "code": 200, "msg": "ok", "data": { } }
```

### 跳过包装

- `@Keep()`：SSE、文件流、第三方回调等
- `@WrapData()`：强制 `data` 包裹

## 错误约定

- 业务异常：`ApiException` + 全局 `AllExceptionsFilter`（实现见 04a）
- 支持 `throw new ApiException(400, 'msg')` 或 `throw new ApiException('msg', 403)`
- `errCode === 401` 时 HTTP 常为 200、body.code 为 401；前端必须以 body.`code` 为准
- HTTP status > 600 时 Filter 会改成 HTTP 200，body 仍带业务 code
- `headersSent` 时不再写 JSON（保护 SSE）
- ORM 异常可另挂 `PrismaClientExceptionFilter`
- 预置 `API_ERRORS` 按域分段（10xxx 用户、20xxx 订单…），避免魔法数散落

## 装饰器标准集

| 装饰器 | 用途 |
| ------ | ---- |
| `@Public()` | 跳过登录 |
| `@Keep()` | 跳过响应包装 |
| `@WrapData()` | 强制 data 包装 |
| `@RequiresPermissions(...)` | 管理端权限 |
| `@RequiresRoles(...)` | 角色（可选） |

新增装饰器必须有常量 key，禁止魔法字符串散落。

## DTO / 实体命名

| 类型 | 命名 |
| ---- | ---- |
| 创建 | `CreateXxxDto` |
| 更新 | `UpdateXxxDto` |
| 查询 | `QueryXxxDto` |
| 响应视图 | `XxxVo` 或直接返回领域对象（项目内统一） |
| 枚举 | `XxxStatus`，值使用 `SCREAMING_SNAKE` 或统一大写字符串 |

## 注意点

- 成功码与字段名一旦选定，**跨项目复用本规范时写进 README 冻结**，避免 0 与 200 并存。
- Swagger 列表示例若只展示元素结构，文档中注明分页字段仍存在。
- 回调接口不要套登录态；用签名 / 白名单。
