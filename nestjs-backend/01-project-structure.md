# 01 项目结构规范（必备）

## 目标

约定目录形状；区分 **最小骨架** 与 **按需目录**。  
裁剪以 [00-required-vs-optional.md](./00-required-vs-optional.md) 为准。

## 关键结论

- **`apps/web` 不是永远必备**；**`apps/sys` 也不是永远必备**。
- **`web` 与 `sys` 二选一或都要**，取决于用户要做 C 端、管理端还是两端。
- **永远建议有的**：`apps/libs`（共享基建）+ 主库 migrations + 接口约定（04/04a）。

## 最小骨架（按用户选择）

### 仅用户侧（C 端 / App / 小程序 API）

```text
.
├── apps/
│   ├── web/
│   ├── libs/
│   └── all-in-one/          # 可选，组装 WebModule
├── prisma/
├── nestjs-backend/
└── …
```

### 仅管理端（运营后台）

```text
.
├── apps/
│   ├── sys/
│   ├── libs/
│   └── all-in-one/          # 可选，组装 SysModule
├── prisma/
├── nestjs-backend/
└── …
```

### 两端都有

```text
apps/web/ + apps/sys/ + apps/libs/ + all-in-one?/
```

`apps/libs` 最小分包：

| 分包 | 内容 |
| ---- | ---- |
| `shared/` | Config、主库、全局 Pipe/Filter/Interceptor（**不要**预挂 Redis/Bull/OSS） |
| `common/` | 统一响应体、工具 |
| `filters/` / `interceptors/` / `exceptions/` | 异常与响应包装 |
| `decorators/` | `@Public` `@Keep`；有 RBAC 再补权限装饰器 |
| `guards/` | 按表面需要再加 JWT / SysJwt / Permission |

## 其它按需目录（未提及不要创建）

```text
apps/queue/        # 异步消费
apps/cmd/          # CLI
# 以及「另一端」web 或 sys（若当前只有一端）
```

| 应用 | 属性 | 职责 | 禁止 |
| ---- | ---- | ---- | ---- |
| `web` | **按需** | 用户侧 API | 没要 C 端时强行创建空壳 |
| `sys` | **按需** | 管理 API、RBAC、运营 | 没要后台时强行创建；用用户 JWT 鉴权 |
| `libs` | 必备 | 共享基建 | 反向依赖业务 app |
| `all-in-one` | 建议 | 只组装**已存在** Module | 在此写业务 |
| `queue` / `cmd` | 可选 | 消费 / 脚本 | 当同步主路径 / 常驻 HTTP |

业务只写在已批准存在的 app；`all-in-one` 只做组装。

## 可选进 libs 的能力

| 能力 | 何时加入 |
| ---- | -------- |
| Redis / Cache | 缓存、验证码 Redis、锁、Sys 单点等已确认 |
| Bull | 已确认队列 |
| OSS | 已确认上传 |
| Sys JWT / Permission | 已确认管理端（或完整 RBAC） |
| 用户 JWT | 已确认 C 端登录 |
| socket-emitter | 已确认实时推送 |

## 业务模块目录

落在**实际存在**的表面：

```text
apps/web/src/<feature>/     # 仅当有 web
apps/sys/src/<feature>/     # 仅当有 sys
```

模板字段同前：`module` / `controller` / `service` / `dto`；Guard、handlers、assets 按需。

## Nest CLI

- 只声明**实际存在**的 project（有 web 登 web，有 sys 登 sys；不要预登记未使用端）
- `~libs/*` → `apps/libs/*`
- 启动带工程名

## 注意点

- 用户只要管理系统 → 结构以 `sys` 为中心，**不必**先造 `web`。
- 用户只说「后台登录」可能不完整 → 按 00「需求补全提示」询问是否上 RBAC，再改目录与代码。
- 结构规范 ≠ 满配 monorepo。
