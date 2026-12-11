# 命名规范

统一命名是为了让「视图文件 ↔ API 模块 ↔（可选）菜单路径 / 权限码」可推断。  
权限码、后端菜单 component 等约定**仅在对应方案启用时适用**（见 [04-scheme-choices.md](./04-scheme-choices.md)）。

## 1. 目录与文件

| 类型 | 规则 | 示例 |
|------|------|------|
| 业务域目录 | 小写，单词用 `-` 或单段名词 | `user/`、`order/`、`recommend-question/` |
| 页面文件 | 小写；列表 `list` / 首页 `index` / 详情 `detail` | `views/order/list.vue` |
| API 模块 | 与 views 域对齐 | `api/order/index.ts` |
| 组件目录 | PascalCase 文件夹 | `components/FileUpload/` |
| 工具文件 | camelCase | `utils/request.ts`、`utils/auth.ts` |
| Store 模块 | camelCase 文件，store id 简洁 | `store/modules/user.ts` → `user` |

**视图与菜单 component 对齐**（启用后端菜单或含 component 字段的方案时强制）：

```text
菜单 component = order/list
文件路径       = src/views/order/list.vue
```

无 `.vue` 后缀；不要写 `@/views/...`。前端静态菜单可用路由 `component` 直接 import，不必使用字符串路径。

## 2. 路由

| 项 | 规则 | 示例 |
|----|------|------|
| `path` | 小写短横线或单段；子路由相对父级 | `order`、`list` |
| `name` | PascalCase，全局唯一 | `OrderList` |
| `meta.title` | 中文短标题 | `订单列表` |
| `meta.icon` | 与图标方案一致的名字 | `list` / `shopping` |
| `hidden` | 不进侧栏 | 详情、分配页 |
| `meta.activeMenu` | 隐藏页高亮的父菜单 path | `/order` |
| `permissions` | 隐藏路由权限码（仅按钮/路由权限方案） | `['system:user:edit']` |

首页、404 等放 `router`；是否登录路由、业务路由静态或动态 → 由方案决定，不默认「必须后端下发」。

## 3. API

| 项 | 规则 | 示例 |
|----|------|------|
| 函数名 | 动词 + 资源；camelCase | `listOrder`、`getOrder`、`addOrder`、`updateOrder`、`delOrder` |
| URL | 相对 `VITE_APP_BASE_API`；RESTful 风格 | `/order/list`、`/order/{id}` |
| 文件导出 | 具名导出，禁止默认导出一大坨匿名对象 | `export function listOrder...` |

同一资源的 CRUD 放同一文件；子资源过多再拆 `api/<domain>/<sub>.ts`。

## 4. 权限码（仅 `scheme.perm.button` / RBAC 等需要时）

未启用权限方案时：**不要**生成权限码与 `v-hasPermi`。

启用时统一形态：

```text
模块:资源:操作
```

| 段 | 说明 | 示例 |
|----|------|------|
| 模块 | 域或子系统 | `system`、`order`、`monitor` |
| 资源 | 名词 | `user`、`role`、`list` |
| 操作 | 动词 | `list`、`query`、`create`、`add`、`edit`、`remove`、`export` |

约定：与后端字符串一致；超管约定项目内统一（如 `admin` / `*:*:*`）。自有权限模型 → 跟用户协议，不强制本格式。

## 5. 组件与指令

| 类型 | 规则 |
|------|------|
| 全局组件名 | PascalCase：`Pagination`、`DictTag` |
| 页面局部组件 | 文件 PascalCase 或与用途一致 |
| 权限指令 | 仅权限方案启用时：`v-hasPermi` / `v-hasRole`，值为数组 |

## 6. Store / 变量

| 类型 | 规则 |
|------|------|
| Store id | 短横线或单词：`user`、`permission`、`tags-view` |
| 列表数据 | `list` / `dataList`；总数 `total`；加载 `loading` |
| 查询对象 | `queryParams`；分页字段与后端约定对齐（如 `pageNum`/`pageSize`） |
| 弹窗 | `open` / `dialogVisible`；表单 `form`；校验 `rules` |

## 7. 环境与 Cookie 键

| 键 | 建议 |
|----|------|
| Token Cookie / 存储键 | 仅鉴权方案需要时；项目内固定一名，全仓唯一 |
| 侧栏状态 | `sidebarStatus`（可选） |
| 记住我 | 仅本地表单，禁止把长期 Token 塞进 localStorage 除非安全评审通过 |

## 8. 主题相关命名

| 项 | 规则 |
|----|------|
| 色源变量 | 统一 `--color-*` 前缀（如 `--color-primary`、`--color-text-secondary`） |
| EP 桥接 | `--el-*` 只做映射，不在业务里当主色源 |
| Token 文件 | 推荐 `src/assets/styles/theme.css` 或 `tokens.scss` |
| Tailwind（若启用） | config 里颜色名与 token 语义对齐（`primary` / `ink.*`），值必须是 `var(--color-*)` |

细则见 [07-theme-tokens.md](./07-theme-tokens.md)。

## 9. 禁止事项

- 业务页塞进 `components/` 根下又不复用
- API URL 写死完整域名（应走 env）
- 权限码同一含义多种写法（`user:list` vs `system:user:list` 混用）
- 菜单 component 与文件路径大小写不一致（尤其 Windows 开发、Linux 构建）
- 业务散落魔法 HEX，或 SCSS / Tailwind 与 token 双色源不一致
