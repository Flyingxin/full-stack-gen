# 架构规范

## 1. 目标形态

管理后台共性只有：

1. **壳 + 业务页**：Layout（侧栏 / 顶栏 / 主区）+ `views`。  
2. **统一请求层**：单一 HTTP 封装、`baseURL`、统一错误提示。  
3. **统一主题色源**：`--color-*` → `--el-*`；禁止业务魔法 HEX。见 [08-theme-tokens.md](./08-theme-tokens.md)。

下列**不是默认架构**，必须先做 [方案选择](./04-scheme-choices.md)：

- 是否登录、Token、路由守卫  
- 菜单前端静态列举 vs 后端下发  
- 是否 RBAC / 按钮权限  
- 是否需要用户·角色·菜单管理页及何种 API 契约  

### 架构启动前置（必做顺序）

1. **方案问卷**（登录 / 菜单 / 权限 / 系统管理）→ [04](./04-scheme-choices.md)  
2. **主题主色**（可跳过 → EP 默认整表）→ [08](./08-theme-tokens.md)  
3. 交付 [CORE](./03-core-modules.md) + 已选方案的最小实现  
4. 点名的 [扩展](./05-extension-modules.md)

用户选 **custom / 其它**：按用户协议实现，**不**默认对齐本仓库若依风格接口。

## 2. 分层示意（CORE）

```mermaid
flowchart TB
  subgraph App
    Entry[main.ts] --> Router[router]
    Entry --> Store[pinia app 等]
    Entry --> UI[layout + views]
  end

  UI --> API[api/*]
  API --> Request[utils/request]
  Request --> Backend[Backend API]
```

鉴权守卫、`getRouters`、`permission` store 等仅在对应方案选中后出现。

## 3. 顶层目录

```text
project-root/
├── docs/
├── public/
├── src/
│   ├── api/                 # 按域拆分；无业务则暂可很瘦
│   ├── assets/styles/       # 含 theme tokens
│   ├── components/          # 跨页复用；CORE 仅 Pagination 等
│   ├── directive/           # 可选：权限方案需要时再加
│   ├── hooks/               # 可选
│   ├── layout/              # 壳
│   ├── plugins/             # 可选
│   ├── router/              # 基础路由；菜单方案决定如何扩展
│   ├── store/modules/       # CORE 至少 app；user/permission 随方案
│   ├── utils/               # request 必备；auth 随方案
│   ├── views/
│   ├── App.vue
│   ├── main.ts
│   ├── permission.ts        # 可选：有守卫需求再加
│   └── settings.ts          # 可选
├── types/
├── .env.*
├── vite.config.ts
└── package.json
```

## 4. 启动链路

**CORE：**

```text
index.html → main.ts（theme → UI → router/store → mount）
         → App.vue → router-view → 首页
```

**若选了需要会话的鉴权方案**，再增加：守卫、拉 profile/RBAC、按菜单方案注册路由等（细节由 04 约束，不在此写死若依步骤）。

## 5. Store

| Store | 级别 | 职责 |
|-------|------|------|
| `app` | CORE | 侧栏、设备等壳状态 |
| `user` | 鉴权方案 | Token、用户信息；RBAC 时含 roles/permissions |
| `permission` / `menu` | 菜单或权限方案 | 动态路由或侧栏数据 |
| `settings` / `tagsView` / `dict`… | 扩展或布局扩展 | 按点名 |

## 6. 布局

```text
Sidebar + Navbar + AppMain
```

菜单数据注入方式由 `scheme.menu.*` 决定。TagsView / TopNav / 水印等为扩展。

## 7. 环境变量

| 变量 | 级别 | 含义 |
|------|------|------|
| `VITE_APP_TITLE` | CORE | 标题 |
| `VITE_APP_ENV` | CORE | 环境 |
| `VITE_APP_BASE_API` | CORE | Axios baseURL |
| 其它 | 可选 | CDN、压缩等 |

## 8. 别名

`@` → `src/`。禁止业务深层相对路径。

## 9. 与业务解耦

架构与方案层不绑定具体业务域。业务在 `views/<domain>` + `api/<domain>`，且仅点名实现。
