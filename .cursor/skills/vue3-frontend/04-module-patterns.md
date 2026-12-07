# 04 模块组织（必备）

说明「加一个功能时代码落在哪」。先裁剪范围见 [00](./00-required-vs-optional.md)。

## 1. 垂直切片

```text
路由 modules/<feature>.ts
  → views/<feature>/…                 （按路由模块成树）
  → views/<feature>/components/*      （私有不可复用拆块；按需）
  → assets/<feature>/…                （该路由静态资源；按需）
  → api/<feature>.ts
  → store/<feature>.ts                （按模块；仅跨页/持久化需要）
  → types/<feature>.*
  → enums/<feature>.ts
  → const/<feature>.ts
  → hooks/useXxx.ts                   （可复用组合式）
```

`views/`、`assets/` 对齐路由模块。  
`store/`、`types/`、`enums/`、`const/` 按**业务模块**分文件，禁止巨无单文件。

## 2. 页面 vs 两种 components

| 位置                          | 装什么                   |
| ----------------------------- | ------------------------ |
| `views/<feature>/*.vue`       | 有路由的业务页           |
| `views/<feature>/components/` | **不可复用**的本模块拆块 |
| `src/components/`             | **跨页可复用**通用 UI    |

出现第二处复用 → 提升到 `src/components/`。

## 3. Layout

1. 路由指向 `src/layout/`，业务页在 `children`。
2. `layout/` 与 `views/` **并列**。
3. 平铺：`index.vue`（含 `RouterView` + 全局弹层）+ 按需 `Header`/`Footer`/`Sidebar`；不套 `layout/components/`；不默认拆 `Main.vue`。
4. 侧栏菜单来自路由 `meta`（若有侧栏）。

## 4. 全局能力挂载

```text
src/layout/index.vue
  └─ Login / Pay / Confirm …
        ▲ store.open()
     views 业务页
```

## 5. Hook 边界

适合：可复用流程（上传/生成到服务器）、SSE、第三方封装、Store 门面。  
不适合：单组件三五行、纯函数（`utils/`）、枚举常量。

## 6. 多模式状态隔离

多条长流程 → 分 Store、分路由、分流式通道；禁止共用易串台 buffer。

## 7. 事件总线 vs Store

需要读当前值 / 持久化 → Store。  
一次性命令 → mitt（可选，勿与 Store 双轨扩散）。

## 8. 扩展步骤

1. 00 裁剪确认
2. 路由 meta
3. 页面骨架
4. types / enums / const
5. `api/`（契约见 05）
6. 需要则 store / hooks
7. 对照 [03](./03-conventions.md) 清单

## 9. 反模式

- 巨型单文件不拆私有 components
- 组件内写死 API 路径
- 同时维护 `services/` + `api/` 双轨
- 未提需求却预置 SSE/WS/支付

本仓对照见 [07-repo-examples.md](./07-repo-examples.md)。
