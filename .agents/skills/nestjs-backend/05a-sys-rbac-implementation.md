# 05a 管理端 RBAC 实现契约（可选）

> 用户明确要运营后台 / 角色权限 / 菜单时落地。原则见 [05-auth.md](./05-auth.md)。  
> **依赖 Redis**（token / 版本 / 用户信息缓存）。引入前按 00 提醒：新增 `apps/sys`（若尚无）+ `SYS_JWT_*` + Redis。  
> **若用户只说「加后台登录」**：先按 00「需求补全提示」询问是否一并做权限 Guard、角色、菜单/`getInfo`/`getRouters`；选最小则只做 login+token，选完整再按本章全量落地。有 `sys` 无 `web` 完全允许。

## 1. 环境

```env
SYS_JWT_SECRET_KEY=
SYS_JWT_EXPIRATION_TIME=
REDIS_HOST=
REDIS_PORT=
REDIS_DB=
```

## 2. Redis Key 约定

```ts
export const USER_TOKEN_KEY = 'admin:user:token';       // + :userId
export const USER_VERSION_KEY = 'admin:user:version';   // + :userId  密码/信息变更版本
export const USER_INFO_KEY = 'admin:user:userinfo';     // + :userId  JSON: permissions/roles/...
```

## 3. 全局 Guard 注册（仅 Sys 应用）

```ts
// apps/sys/.../sys.module.ts
providers: [
  { provide: APP_GUARD, useClass: SysJwtAuthGuard },
  { provide: APP_GUARD, useClass: RoleAuthGuard },
  { provide: APP_GUARD, useClass: PermissionAuthGuard },
]
```

顺序固定：JWT → Role → Permission。

## 4. SysJwtAuthGuard

```ts
export class SysJwtAuthGuard extends AuthGuard('sys-jwt') {
  canActivate(context: ExecutionContext) {
    const req = context.switchToHttp().getRequest();
    if (!req.path.startsWith('/api/sys/')) return true; // 非管理路径放行
    const isPublic = this.reflector.getAllAndOverride(PUBLIC_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (isPublic) return true;
    return super.canActivate(context);
  }

  handleRequest(err, user) {
    if (err || !user) throw err || new ApiException('登录状态已过期', 401);
    return user;
  }
}
```

Strategy：`secretOrKey = SYS_JWT_SECRET_KEY`，校验后调 `authService.validateToken`。

## 5. Token 签发与校验

```ts
// login
const payload = { userId, pv: 1 };
await this.cacheUserInfo(userId); // 写 USER_INFO_KEY，含 permissions/roles
const token = this.jwtService.sign(payload);
await redis.set(`${USER_TOKEN_KEY}:${userId}`, token, 'EX', expires);
await redis.set(`${USER_VERSION_KEY}:${userId}`, '1');
return { token };

// validateToken
const cached = await redis.get(`${USER_TOKEN_KEY}:${userId}`);
if (restoken !== cached) throw new ApiException('登录状态已过期', 401);
const ver = await redis.get(`${USER_VERSION_KEY}:${userId}`);
if (String(pv) !== ver) throw new ApiException('登录状态已过期', 401);
return JSON.parse(await redis.get(`${USER_INFO_KEY}:${userId}`));
```

含义：JWT 证明身份；**Redis 精确匹配实现单点与踢下线**；改密升 `pv`。

## 6. Permission / Role Guard

```ts
// PermissionAuthGuard 要点
const meta = reflector.getAllAndOverride<PermissionObj>(PERMISSION_KEY_METADATA, ...);
if (!meta?.permissionArr?.length) return true;          // 无注解 = 登录即可
if (user.permissions?.includes('*:*:*')) return true;   // 超管
// LogicalEnum.or | and 比对 permissionArr
// 失败 throw new ApiException('权限不足' / 等价文案)
```

RoleGuard 类似；`admin` 角色可绕过（按团队约定）。

## 7. 装饰器

```ts
export const Public = () => SetMetadata(PUBLIC_KEY, true);

export const RequiresPermissions = (
  permissions: string | string[],
  logical: LogicalEnum = LogicalEnum.or,
) => {
  const permissionArr = Array.isArray(permissions) ? permissions : [permissions];
  return SetMetadata(PERMISSION_KEY_METADATA, { permissionArr, logical });
};
```

```ts
@Public()
@Post('login')
login() { /* … */ }

@Get()
@RequiresPermissions('operation:article:list')
list() { /* … */ }

@Post('upload-signature')
@RequiresPermissions(['operation:article:add', 'operation:article:edit']) // 默认 OR
signature() { /* … */ }
```

权限码格式：`<domain>:<module>:<action>`，与菜单按钮 **同一字符串**。

## 8. 登录控制器最小集

| 路由 | 装饰 | 说明 |
| ---- | ---- | ---- |
| `GET /api/sys/captchaImage` | `@Public` | 验证码 |
| `POST /api/sys/login` | `@Public` | 账密 → token |
| `GET /api/sys/getInfo` | 登录 | 权限与用户 |
| `GET /api/sys/getRouters` | 登录 | 动态菜单 |
| `POST /api/sys/logout` | `@Public` 或登录 | 删 Redis token |

## 9. 成熟度自检

- [ ] 仅 `/api/sys/` 走 SysJwt；`@Public` 生效
- [ ] Redis token + version 校验
- [ ] `@RequiresPermissions` 与菜单码一致
- [ ] `*:*:*` 仅超管
- [ ] 用户 JWT 与 Sys JWT 密钥分离
