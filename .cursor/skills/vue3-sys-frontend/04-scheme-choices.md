# 方案选择（开工必问）

登录、菜单、权限、系统管理**不是必备**。不同后台差别很大：有的前端写死菜单、无按钮权限；有的整套后端 RBAC（如本仓库若依风格）。  

**规则：生成相关代码之前，必须先完成下列问卷；用户未选则只停在 CORE，不擅自假设。**

若用户选择的方案**不在下表**（自研协议、第三方 Auth、无登录内嵌页等）：

1. 按用户描述实现，**不要**套用本规范里的若依式接口（`/login`、`/getInfo`、`/getRouters`、`system:user:*` 等）。  
2. 不要为了「对齐参考项目」去抄 `views/system/**`。  
3. 仍遵守：目录分层、命名习惯、主题 token、按需扩展（见其它文档）。

---

## 0. 问卷模板（直接发给用户）

```text
【后台方案选择】请确认（可多选说明；不确定可先选最简单的）：

1. 登录 / 会话
   A. 不需要登录（内网或入口已鉴权）
   B. 简单登录（有登录页 + Token/Cookie，无角色权限模型）
   C. 会话 + 用户信息（登录后拉 profile，仍无 RBAC）
   D. 完整 RBAC 会话（roles + permissions，类若依 getInfo）
   E. 其它（请描述）

2. 侧栏菜单来源
   A. 前端静态列举（路由表 / 本地 menu 配置）
   B. 后端下发菜单树再映射视图（类 getRouters）
   C. 其它（请描述）

3. 权限控制
   A. 无（所有登录用户或所有访客看同一套）
   B. 仅路由/菜单级（看不到的菜单不注册或不展示）
   C. 菜单 + 按钮级（指令或工具函数按权限码显隐）
   D. 其它（请描述）

4. 系统管理类页面（账号/角色/菜单配置后台）
   A. 不需要
   B. 需要，但按我们自己的接口与页面（非若依模块）
   C. 需要若依风格：用户 + 角色 + 菜单管理（及对应 API 约定）
   D. 其它（请描述）

5. 品牌主色 HEX（可跳过 → Element Plus 默认）
```

未回答 1–4 时：**禁止**生成登录守卫、动态路由、`v-hasPermi`、`views/system/user|role|menu`。

---

## 1. 登录 / 会话方案

| ID | 方案 | 交付要点 | 不交付 |
|----|------|----------|--------|
| `scheme.auth.none` | 无登录 | 无登录页、无 Token 存储 | 守卫、getInfo |
| `scheme.auth.simple` | 简单登录 | 登录页 + 存 Token + 请求头携带；可选登出 | roles/permissions、按钮权限 |
| `scheme.auth.profile` | 登录 + 用户信息 | 在 simple 上增加 profile 接口与 store 用户字段 | RBAC、系统管理页 |
| `scheme.auth.rbac` | RBAC 会话 | roles、permissions；守卫内拉齐会话后再进页 | 不等于自动生成系统管理三页 |
| `scheme.auth.custom` | 用户自述 | **仅按用户协议**；禁止默认若依路径与字段 | — |

**接口：** 仅当用户选了规范内 B/C/D 且未声明自有协议时，才可参考常见形态（如 `POST /login` → token）。选 E/custom 或明确「不跟现有管理端」→ 以用户/OpenAPI 为准。

---

## 2. 菜单来源方案

| ID | 方案 | 交付要点 |
|----|------|----------|
| `scheme.menu.static` | 前端静态列举 | `router` 或 `menus.ts` 写死树；Sidebar 直接读；**默认优先推荐给无后台菜单服务的项目** |
| `scheme.menu.backend` | 后端下发 | 菜单 API + `component` → `views/**` 映射 + `addRoute`（若需要） |
| `scheme.menu.custom` | 用户自述 | 按描述；不假设 `getRouters` 数据结构 |

说明：

- 选 static **不必**创建 `api/menu.ts`、不必 `permission` store 的后端生成逻辑。  
- 选 backend **才**需要约定菜单 JSON 与视图路径映射；字段以用户后端为准，若依形仅是可选参考。

---

## 3. 权限控制方案

| ID | 方案 | 交付要点 |
|----|------|----------|
| `scheme.perm.none` | 无 | 不做指令、不做权限码 |
| `scheme.perm.route` | 仅路由/菜单级 | 靠菜单过滤或路由 meta；无按钮指令 |
| `scheme.perm.button` | 按钮级 | `v-hasPermi` / `v-hasRole` 或等价工具；需权限码数据源（通常配合 `scheme.auth.rbac`） |
| `scheme.perm.custom` | 用户自述 | 按描述 |

依赖建议：`scheme.perm.button` 通常需要 `scheme.auth.rbac`（或 custom 提供同等数据）。缺依赖时先问用户，不擅自升级鉴权方案。

权限码命名（`模块:资源:操作`）**仅在启用按钮级或后端 RBAC 菜单时**采用；见 [02-naming.md](./02-naming.md)。

---

## 4. 系统管理页面方案

| ID | 方案 | 交付要点 |
|----|------|----------|
| `scheme.sys.none` | 不需要 | 不生成 `views/system/**` 管理页 |
| `scheme.sys.custom` | 自有后台 | 按用户接口做页面；**禁止**复制若依 user/role/menu 模块当模板凑数 |
| `scheme.sys.ruoyi` | 若依风格三件套 | 用户 / 角色 / 菜单页 + 与之匹配的 API 约定；部门字典等仍要另点名扩展 |
| `scheme.sys.other` | 其它 | 按描述 |

> 「要权限」≠「要系统管理页面」。可以后端管权限、前端只消费，而不做菜单配置 UI。

---

## 5. 常见组合（示例，非默认）

| 场景 | 建议组合 |
|------|----------|
| 内部工具、人少、菜单固定 | `auth.simple` 或 `none` + `menu.static` + `perm.none` + `sys.none` |
| 要登录，菜单写死，暂无按钮权限 | `auth.simple|profile` + `menu.static` + `perm.none|route` + `sys.none` |
| 完整运营后台（类本仓库） | `auth.rbac` + `menu.backend` + `perm.button` + `sys.ruoyi` |
| 已有自研权限中心 | 全部 `*.custom`，对接用户文档 |

**没有任何组合是静默默认值。** 问卷未完成前只交付 [03-core-modules.md](./03-core-modules.md)。

---

## 6. AI 行为约束

1. 新后台 / 大改接入方式 → **先贴问卷**，等用户选项（或 E 自述）。  
2. 选项落在 A–D → 按对应 `scheme.*` 最小交付，不顺带升级。  
3. 选项为 E/custom/other → **禁止**用本仓库 `api/login.ts`、`getRouters`、`system/*` 当默认契约。  
4. 回复中写明：`已选方案：…` / `未启用：…`。  
5. 方案与扩展模块（监控、字典、Tailwind…）正交：方案定接入方式，扩展定点名功能。
