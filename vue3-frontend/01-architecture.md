# 01 架构范式（必备）

> 先裁剪再实现：见 [00-required-vs-optional.md](./00-required-vs-optional.md)。  
> 环境 / Docker / 局域网：见 [02-dev-guide.md](./02-dev-guide.md)。  
> 接口联调：见 [05-api-integration.md](./05-api-integration.md)。

## 1. 目标形态

单页应用（SPA）：

```text
index.html → main.ts → App.vue → RouterView
                              └─ Layout（侧栏 + 主区 + 全局弹层）
                                    └─ 业务页面（views）
```

职责拆分：

| 层                             | 职责                                                               | 不该做的事                                                       |
| ------------------------------ | ------------------------------------------------------------------ | ---------------------------------------------------------------- |
| `layout/`                      | 应用壳（侧栏、顶栏、主区组装、全局弹层挂载）                       | 写具体业务页面内容                                               |
| `views/`                       | 按**路由模块**成树的业务页；复杂页可带私有 `components/`           | 堆砌壳层；把跨页通用 UI 塞进来                                   |
| `components/`（`src/` 下）     | **跨页可复用**的通用 UI                                            | 只服务单一路由页的私有块（那类放 `views/<feature>/components/`） |
| `api/`                         | 只描述「怎么调后端」                                               | 夹带 UI 状态、Message 弹窗                                       |
| `store/`                       | 跨组件共享状态；**按模块**组织                                     | 把所有局部表单状态都塞进全局；无关模块揉成一个大 store           |
| `hooks/`                       | **可复用**的组合式函数（如上传/生成文件到服务器、SSE、支付门面等） | 单页一次性逻辑；无状态的纯函数（那类放 `utils/`）                |
| `assets/`                      | 静态资源（图、字体、全局样式、worker 等）；**按路由/模块成树**     | 把业务逻辑、组件塞进来                                           |
| `types/` / `enums/` / `const/` | 类型、枚举、常量；**按模块**组织                                   | 魔法字符串散落在页面里                                           |
| `utils/`                       | 无 UI 的纯工具与基础设施                                           | 依赖具体页面组件；可复用的组合逻辑（应进 `hooks/`）              |

## 2. 推荐目录

```text
<repo-root>/
├── env/                 # 环境变量（开发 / 测试 / 生产），见 §9
│   ├── .env.development
│   ├── .env.test
│   └── .env.production
├── Dockerfile           # 生产镜像构建
├── Dockerfile_test      # 测试镜像构建
├── tailwind.config.js   # Tailwind CSS 主题与扫描范围（颜色引用 CSS 变量，见 06）
├── postcss.config.js    # PostCSS（常含 tailwind / autoprefixer，按需）
├── nginx/               # 容器 nginx 配置（Dockerfile 必备）
└── src/
    ├── main.ts
    ├── App.vue
    ├── api/                 # 按业务域 / 模块拆分
    ├── assets/              # 静态资源；按路由模块成树
    │   ├── styles/          # 全局样式、theme tokens
    │   ├── fonts/           # 全局字体（按需）
    │   └── <route-module>/  # 该路由下用到的图等
    ├── components/          # 跨页可复用 UI
    ├── const/               # 常量；按模块
    ├── enums/               # 枚举；按模块
    ├── hooks/               # 可复用组合式函数 useXxx.ts
    ├── router/
    │   ├── index.ts
    │   └── modules/
    ├── store/               # Pinia；按模块
    ├── types/               # 类型；按模块
    ├── utils/               # request、sse、format…
    ├── layout/              # 应用壳（与 views 并列；部件平铺）
    │   ├── index.vue        # 组装 + RouterView + 全局弹层
    │   ├── Header.vue       # 顶栏（按需）
    │   ├── Footer.vue       # 底栏（按需）
    │   └── Sidebar.vue      # 侧栏（按需）
    └── views/               # 按路由模块成树
        └── <feature>/
            ├── index.vue
            ├── <sub>/
            └── components/  # 私有不可复用拆块（按需）
```

### 目录组织规则（摘要）

| 目录                                   | 成树依据           | 说明                                                                                            |
| -------------------------------------- | ------------------ | ----------------------------------------------------------------------------------------------- |
| `views/`、`assets/`                    | **路由模块**       | 与 `router/modules` 对齐，便于按页查找资源与页面                                                |
| `store/`、`types/`、`enums/`、`const/` | **业务模块**       | 一模块一份（或一子目录），避免巨型 `index` 与跨域耦合                                           |
| `hooks/`                               | 按可复用能力       | 存放组合式函数；例：生成/上传文件到服务器、流式请求、登录弹层门面                               |
| `api/`                                 | 业务域 / 模块      | 与后端域或前端模块对齐                                                                          |
| `layout/`                              | 固定壳             | 与 `views` 并列；`RouterView` 合在 `index.vue`                                                  |
| `env/`（根目录）                       | 开发 / 测试 / 生产 | `.env.development` / `.env.test` / `.env.production`                                            |
| `Dockerfile*`（根目录）                | 测试 / 生产镜像    | `Dockerfile_test` + `Dockerfile`，分别跑 `build:test` / `build`                                 |
| `tailwind.config.js`（根目录）         | Tailwind 配置      | `content` 扫描路径、`theme.extend.colors` → `var(--color-*)`；若有 `important` scope 须文档说明 |

**`layout/` 与 `views/` 并列；壳内平铺；不必默认拆 `Main.vue`**（主区 `RouterView` 写在 `index.vue` 即可）。

**两种 `components` 必须区分：**

| 位置                          | 装什么                                     | 不装什么                                            |
| ----------------------------- | ------------------------------------------ | --------------------------------------------------- |
| `src/components/`             | 跨页、可复用的通用组件                     | 某一页私有的大段拆块                                |
| `views/<feature>/components/` | **仅本路由模块使用、不可复用**的私有子组件 | 已被多页引用的通用 UI（应上移到 `src/components/`） |

页面庞大时允许私有 `components/`；出现第二处复用再提升到 `src/components/`。

**`hooks` vs `utils`：** 需要 Vue 响应式 / 生命周期 / 与 Store·请求协作的可复用流程 → `hooks/`；纯函数、格式化、环境判断 → `utils/`。

路径别名：`@/` → `src/`；可选 `~/` → 仓库根。

## 3. 架构启动前置：主题配色（必做）

在搭目录、写第一页业务之前，必须完成主题决策（用户事后说「改主题色」时同样走表单）：

1. **贴出** [06-theme-tokens.md](./06-theme-tokens.md) 中的**【主题配色表单】**，让用户自填 HEX。
2. **已填字段** → 写入对应 `--color-*`；主色已填则推导 hover/active/disabled 与 light/dark（用户未单独填这些时）。
3. **未填字段** → 自适应：主色相关由主色推导，其余用 Element Plus 默认；**整表跳过** → 整表 EP 默认（不要留空变量）。
4. 映射到 Element Plus `--el-*`（及 Tailwind `var(--color-*)`）。

颜色只在 token 文件声明一次，业务与 EP 都消费变量，禁止组件内散落 HEX。

## 4. 启动链范式

推荐顺序：

1. 引入全局样式（**含 theme tokens**，最先加载）
2. 创建 Pinia（含持久化插件，如需）
3. 创建/注入事件总线（如 mitt），或明确「只用 Store、不用总线」
4. `app.use(router).use(pinia).mount('#app')`
5. 根组件只放：UI 库 ConfigProvider、全局弹层、`<RouterView />`

**原则：** 启动文件保持薄；副作用（埋点、字体、邀请参数解析等）可放 `App.vue` 或独立 bootstrap 模块，但不要在 `main.ts` 堆业务。

## 5. 路由范式

| 约定     | 说明                                                                   |
| -------- | ---------------------------------------------------------------------- |
| 模块化   | `router/modules/*.ts` 导出路由数组，在 `index.ts` 展开                 |
| 懒加载   | 页面组件一律 `() => import('...')`                                     |
| 布局嵌套 | 需侧栏的页面：路由 `component` 指向 `layout/`，业务页挂在其 `children` |
| meta     | 用 `title`、`isSidebar`、权限标记等扩展，避免魔法字符串散落            |
| 守卫     | 默认只做标题、埋点、历史栈；**登录策略二选一且全仓一致**（见下）       |

### 登录策略（选一种，写进项目约定）

**A. 路由守卫强制登录**（常见后台）  
未登录 → `next('/login')`。

**B. 接口驱动弹层登录**（本仓库采用）  
无全局鉴权守卫；401 清凭证并打开登录弹层。适合「先逛后登」、扫码弹窗产品。

新项目不要混用两套，否则 AI/同事会改乱。

## 6. 状态范式（Pinia）

| 类型                           | 放 Store？ | 说明                                        |
| ------------------------------ | ---------- | ------------------------------------------- |
| 用户信息、Token 衍生态         | 是         | 可 persist                                  |
| 全局弹层开关（登录/支付/确认） | 是         | 不必 persist                                |
| 跨路由长流程草稿               | 是         | 明确用 `localStorage` 还是 `sessionStorage` |
| 单页表单临时字段               | 否         | 组件内 `ref`                                |
| 服务端列表缓存                 | 按需       | 字典等可 Store；一次性列表用页面状态        |

写法允许 Options Store 与 Setup Store 并存；**同一模块内保持一种**。  
工厂型 Store（如按 `projectId` 隔离）要在规范里标明调用方式，避免当成无参 `useXxxStore()`。

## 7. UI 与布局范式

```text
src/layout/          ← 与 views 并列，部件平铺
├── index.vue        ← Header/Sidebar/Footer（按需）+ RouterView + 全局弹层
├── Header.vue       ← 顶栏（按需）
├── Footer.vue       ← 底栏（按需）
└── Sidebar.vue      ← 侧栏（按需；有则菜单常来自 routes.meta）

src/views/<feature>/ ← 只放业务页
```

- 壳层在 `layout/`，业务页在 `views/`，目录上保持并列；壳部件直接平铺。
- `RouterView` 默认合在 `index.vue`，不强制拆 `Main.vue`。
- 壳层负责「永远在」的能力；业务页不负责挂载全局登录框。
- 打开弹层：`store.action` 或 `useXxx().open()`，而不是到处 `router.push`。

## 8. 样式架构范式

| 机制                           | 用途                                                                                              |
| ------------------------------ | ------------------------------------------------------------------------------------------------- |
| **CSS 变量主题 token（优先）** | `--color-primary` 等；一处修改，渗透 EP + 业务，详见 [06-theme-tokens.md](./06-theme-tokens.md)   |
| 全局 SCSS 变量 / mixin         | 滚动条、路径前缀等；主题色应桥接到 CSS 变量，避免第二套 HEX                                       |
| 工具类（自研或 Tailwind）      | 配置在根目录 `tailwind.config.js`；颜色类引用 token；若 `important: '.scope'`，**必须包作用域类** |
| 组件 `scoped` + `:deep`        | 默认写法                                                                                          |
| UI 库主题                      | 通过 `--el-*` ← `--color-*` 映射，而不是每个页面覆盖                                              |

## 9. 环境与构建范式

**细则见 [02-dev-guide.md](./02-dev-guide.md)**（对齐后端 skill 的「开发与部署」章）。架构阶段至少满足：

| 必备项        | 要点                                                                           |
| ------------- | ------------------------------------------------------------------------------ |
| 根目录 `env/` | `.env.development` / `.env.test` / `.env.production`；`VITE_*`；键名三环境对齐 |
| 局域网开发    | `pnpm dev` → `--host 0.0.0.0`（或 `server.host: true`）                        |
| Docker        | `Dockerfile`（生产 `build`）+ `Dockerfile_test`（测试 `build:test`）           |
| Tailwind      | 根目录 `tailwind.config.js`；颜色引用 CSS 变量（06）                           |

接到「只改业务、不动环境」的需求时，不要顺便改 Docker/env，除非 00 裁剪已确认。

## 10. 质量门禁范式

- ESLint（Vue3 + TS）+ Prettier + Stylelint
- Husky + lint-staged
- Commit Message：Conventional Commits（`feat|fix|docs|…`）
- 禁止父级相对路径导入（可用 ESLint `no-restricted-imports`）

## 11. 架构示意

```text
┌──────────────────────────────────────────┐
│ App（ConfigProvider）                     │
│  └─ layout/index（RouterView + 按需 Header/Footer/Sidebar）│
│       ├─ RouterView → views/*（业务页）                    │
│       └─ 全局 Login / Pay / Confirm                        │
└──────────────────────────────────────────┘
         │                │
         ▼                ▼
   api + request     SSE / WS / Worker
         └────────┬───────┘
                  ▼
               Backend
```
