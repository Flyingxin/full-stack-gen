# 必备模块（CORE）

CORE 只保证：**能跑起来的后台壳 + 统一工程约定**。  
登录、菜单来源、权限/RBAC、用户角色菜单管理页等**一律不是 CORE**，见 [04-scheme-choices.md](./04-scheme-choices.md)，**开工前必须先让用户选方案**。

## 总表（仅此范围默认交付）

| 模块 | 路径建议 | 职责 | 最低交付 |
|------|----------|------|----------|
| 工程壳 | 根配置 + `main.ts` | 构建、入口、别名、环境变量、UI 库接入 | 可 `dev` / `build` |
| 主题 token | `assets/styles/theme.*` | `--color-*` 唯一色源 + `--el-*` 映射 | 有主色或 EP 默认整表；`main` 最先引入 |
| 布局壳 | `layout/` | 侧栏槽位 + 顶栏 + 主区 | 能承载页面；菜单数据来源由方案决定 |
| 路由基础 | `router/` | 首页、404、业务路由挂载方式 | 能进入首页；**不预设**登录守卫/动态 addRoute |
| 请求层 | `utils/request` | Axios 实例、`baseURL`、超时、统一错误提示 | 可发请求；**Token/401 登出**随鉴权方案再加 |
| 应用状态（壳） | `store/modules/app` | 侧栏折叠、设备宽度等 | 布局可交互 |
| 基础组件 | `components/` 子集 | 列表刚需 | Pagination；图标方案（侧栏需要时） |
| 首页 / 404 | `views/index`、`404` | 落地与兜底 | 简单即可 |

**明确排除（选方案后再做）：**

- 登录页 / Token / 路由守卫白名单  
- 后端 `getRouters` / 前端权限指令 / roles·permissions  
- `views/system/user|role|menu` 及同类「若依式」系统管理  
- 业务域页面、监控、工具、Tailwind 等  
- **全栈新产品**：`Dockerfile` / `Dockerfile_test` 由编排 [04-app-images](../full-stack-gen/04-app-images.md) 必交付，不属于上面的排除项  

---

## 1. 工程壳

- `package.json`：`dev` / `build` / `build:test` / `preview`  
- 全栈新产品另含 `Dockerfile`、`Dockerfile_test`、`nginx/default.conf.template`（见编排 04）
- Vite + Vue 3 + TS + 别名 `@`
- `.env.development` / `.env.production`（`VITE_APP_TITLE` / `ENV` / `BASE_API`）
- Element Plus（或约定 UI）引入方式项目内统一
- 主题：见 [08-theme-tokens.md](./08-theme-tokens.md)

## 2. 主题 token

1. 架构阶段或用户要改主题色时，贴 [08-theme-tokens.md](./08-theme-tokens.md) 的**【主题配色表单】**，由用户自填。  
2. **已填用用户值**；**未填走自适应**（主色推导梯度 / 其余 EP 默认）；整表跳过则 **EP 默认整表**写入 `--color-*`。  
3. 映射 `--el-*`；`main` 最先引入。  
禁止业务魔法 HEX。Tailwind / 暗色 / 换肤面板 → 扩展或方案外另议。

## 3. 布局壳

```text
Sidebar（菜单列表由方案注入） + Navbar + AppMain(router-view)
```

- CORE 只提供壳与「渲染菜单树」的能力接口（props / store 任一），**不绑定** `/getRouters` 或 RBAC。  
- TagsView、TopNav、水印、Settings → 扩展。

## 4. 路由基础

- 至少：`/` → 首页、`404`。  
- 业务路由：按所选**菜单方案**挂静态表或动态注册；CORE 不写死某一种。  
- **不默认**创建依赖 Token 的 `permission.ts` 守卫。

## 5. 请求层

**默认具备：** `baseURL`、timeout、JSON、业务 code 成功/失败提示。  

**默认不具备（鉴权方案选中后再加）：** 自动 Bearer、Cookie Token、401 强制登出、`isToken: false` 约定等。

接口路径与字段：**以用户后端或所选方案为准**；未选「规范内后端 RBAC 方案」时，**不要**套用本仓库若依风格的 `/login`、`/getInfo`、`/getRouters`。

## 6. 基础组件

| 组件 | CORE | 说明 |
|------|------|------|
| Pagination | ✅ | 列表常用 |
| 图标方案 | ✅（侧栏需要时） | SvgIcon 或 EP 图标，择一 |
| 上传/编辑器/封装表/打印… | ❌ | 扩展 |

## 7. CORE 完成定义（DoD）

- [ ] 可安装、可启动、可打开首页与 404  
- [ ] 主题 token 生效（或已回落 EP 默认）  
- [ ] 布局壳可用；菜单数据接入方式已由**方案问卷**确定（实现可在下一步）  
- [ ] 请求层可调通至少一个健康检查或占位接口（若暂无后端，可先保留封装）  
- [ ] **未**擅自生成登录/RBAC/系统管理/业务域/未点名扩展  
- [ ] 全栈新产品已落盘 `Dockerfile` + `Dockerfile_test`（编排 04；不是可选扩展）  
