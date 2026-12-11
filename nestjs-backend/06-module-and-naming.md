# 06 模块划分与命名规范（必备）

> 命名规则始终适用。权限码、队列名、WS 事件名等**仅在对应可选能力存在时**才进入词表，不要预先编造。

## 目标

让模块边界、路由、文件名、权限码、队列名使用同一套词表，降低跨项目沟通成本。

## 模块划分原则

1. **按业务能力分模块**，不按技术分层建顶层目录（`controllers/` 一把梭禁止）。
2. 一个模块 = 一个领域名词（`auth` `order` `project`），可含多个 controller。
3. 用户端与管理端**同名模块可并存**（`web/order` 与 `sys/order`），通过路径前缀区分。
4. 跨模块复用经 Service 或 libs，禁止复制粘贴 DTO 后长期分叉。

## 目录与文件命名

| 对象 | 规范 | 示例 |
| ---- | ---- | ---- |
| 功能目录 | kebab-case | `quick-analysis` `related-doc` |
| 模块文件 | `<name>.module.ts` | `order.module.ts` |
| 控制器 | `<name>.controller.ts` | `order.controller.ts` |
| 服务 | `<name>.service.ts` | `order.service.ts` |
| DTO | `<action>-<name>.dto.ts` 或聚合 `dto/` | `create-order.dto.ts` |
| Guard | `<name>-auth.guard.ts` | `or-simple-auth.guard.ts` |
| Processor | `<name>.processor.ts` | `order.processor.ts` |
| 常量 | `const/` 或 `*.constants.ts` | `task.constants.ts` |

类名使用 PascalCase，与文件名对应：`OrderService` ↔ `order.service.ts`。

## 路由命名

| 层级 | 规范 |
| ---- | ---- |
| 全局 | `/api` |
| 管理端 | `/api/sys/<module>` |
| 用户端 | `/api/<module>` |
| 资源 ID | `/:id`（或 `/:uuid`，项目内统一） |
| 子资源 | `/:id/<sub>` |
| 动作 | `/:id/<verb>`（publish、cancel、favorite） |

Controller 上 `@Controller('order')`，不要写上 `/api`（前缀全局挂载）。

## 权限码与菜单对齐

```text
权限码 operation:article:edit
  ↔ 菜单/按钮 perms 字段同名
  ↔ 路由 /api/sys/article/:id PUT
  ↔ 目录 apps/sys/src/article
```

## 数据库命名

| 对象 | 建议 |
| ---- | ---- |
| 表名 | `snake_case`；管理表加 `sys_` 前缀 |
| 主键 | `id`；业务外键 `<table>_id` |
| 时间 | `created_at` / `updated_at`（Prisma 字段可映射 camelCase） |
| 枚举 | schema 内统一风格，变更走 migration |

## 环境变量命名

```text
<DOMAIN>_<ITEM>
```

- `JWT_SECRET_KEY` / `SYS_JWT_SECRET_KEY`
- `BULL_REDIS_HOST`（队列专用加 `BULL_` 前缀）
- 业务开关 `ENABLE_<FEATURE>`

## 队列与事件命名

| 类型 | 规范 | 示例 |
| ---- | ---- | ---- |
| 队列名 | 产品或域短名 | `myapp` |
| Job名 | `domain.action` 点分 | `order.refund.query` |
| WS 事件 | `snake_case` | `mp_login_rst` |
| SSE event | `domain_snake_case` | `task_started` |

## 模块清单维护

每个项目在仓库内维护一张「模块注册表」（可放在本文件附录或单独 `MODULES.md`）：

| 模块 | web 前缀 | sys 前缀 | 权限 domain | 备注 |
| ---- | -------- | -------- | ----------- | ---- |
| auth | `/api/auth` | — | — | 登录 |
| order | `/api/order` | `/api/sys/order` | `system:order` | |

新模块合并前必须更新该表。

## 注意点

- 命名一旦对外（路由、权限、事件），视为公共 API，变更需版本或兼容期。
- 避免拼音与英文混用；团队选定一种自然语言词根（推荐英文）。
- 缩写进入词表（如 `sys` `oss` `qa`）后全文统一，不在别处写全称路径。
