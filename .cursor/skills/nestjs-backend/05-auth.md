# 05 鉴权与权限规范（条件必备）

> **裁剪**：需求未提登录 → 整章可不落地。  
> 仅用户登录 → 只做「用户端」小节。  
> 管理端 RBAC → 读实现契约 [05a-sys-rbac-implementation.md](./05a-sys-rbac-implementation.md)。  
> 扫码登录还需 07/07a。见 [00-required-vs-optional.md](./00-required-vs-optional.md)。

## 目标

在需要身份时，提供可复用模型；有管理端时再做双端隔离。

## 身份模型

### 用户端（提到登录 / 个人资源时）

| 端 | 主体 | Token | Guard |
| -- | ---- | ----- | ----- |
| 用户端 `web` | `User` | `JWT_SECRET_KEY` | `AuthGuard('jwt')` / Optional 等 |

### 管理端（可选：提到后台 / RBAC 时）

| 端 | 主体 | Token | Guard |
| -- | ---- | ----- | ----- |
| 管理端 `sys` | `SysUser` | `SYS_JWT_SECRET_KEY` | 全局 SysJwt + Role + Permission |

**硬规则**：若两端都存在，token 禁止互通；密钥与 Guard 分离。未建 `sys` 时不要预留 `SYS_JWT_*`。

## HTTP 鉴权头

```http
Authorization: Bearer <accessToken>
```

## 用户端能力（按需勾选）

| 能力 | 属性 | 建议路由 | 说明 |
| ---- | ---- | -------- | ---- |
| 账密登录 | 常用 | `POST /api/auth/login` | accessToken + expiresIn |
| 当前用户 | 常用 | `GET /api/auth/me` | 需登录 |
| 手机登录 | 可选 | `POST /api/auth/login/mobile` | 提到验证码/手机再做；可能需 Redis/短信 |
| 第三方登录 | 可选 | `POST /api/auth/login/<provider>` | 提到微信等再做 |
| 扫码登录 | 可选 | `GET /api/auth/qrcode` + WS | 必须同时触发 07；先做架构提醒 |

### Token 载荷最低字段

```ts
{ id: number | string }  // 主体主键
```

扩展 scope（如邮件一次性 token）必须可区分，并在 Strategy 中拒绝串用。

### Guard 选型

| Guard | 场景 |
| ----- | ---- |
| 强制登录 | 写操作、个人资源 |
| Optional | 可读可游客，登录后体验增强 |
| 严格读守卫 | 「无头=游客；有头必须合法」——非法不降级 |

## 管理端能力（整节可选）

仅当用户明确要运营后台 / 权限菜单时实现；并先确认已批准 `apps/sys`。

| 能力 | 建议路由 |
| ---- | -------- |
| 验证码 | `GET /api/sys/captchaImage`（Public） |
| 登录 | `POST /api/sys/login` |
| 用户信息 / 权限 | `GET /api/sys/getInfo` |
| 动态路由 | `GET /api/sys/getRouters` |
| 登出 | `POST /api/sys/logout` |

### 推荐增强

- Redis 存当前 token 或密码版本，支持踢下线 / 改密失效
- 操作日志拦截器仅挂管理端

## 权限码命名

格式：

```text
<domain>:<module>:<action>
```

示例：

```text
system:user:list
system:user:edit
operation:article:publish
monitor:job:query
```

| 段 | 约定 |
| -- | ---- |
| domain | `system` / `operation` / `monitor` 等固定词表 |
| module | 与功能目录或菜单路由对应 |
| action | `list` `query` `add` `edit` `remove` `export` `publish` … |

菜单按钮（前端）与 `@RequiresPermissions` **同一字符串**，禁止代码里写 A、菜单配 B。

## 角色与权限

- 角色绑定权限码集合
- 超级权限可用 `*:*:*`（谨慎授予）
- 新建模块上线清单：表结构 → API → 权限码 → 菜单 → 角色授权 → 验收账号

## 注意点

- Public 接口清单要短，并在评审中明示。
- 管理端「永久 token / 机器账号」若存在，必须独立头或独立签发通道，并审计。
- 跨端调用（用户服务调管理能力）走服务端凭证，不把 sys token 下发给 C 端。
