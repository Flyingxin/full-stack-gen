# 开发约定

在 **CORE + 已选方案 + 点名扩展** 前提下加功能。

## 1. 新增业务页

仅需求点名时执行。

### View

`src/views/<domain>/<page>.vue`；容器常用 `app-container`；私有组件放 `components/` 子目录。

按钮权限指令：**仅当**已选 `scheme.perm.button`（或 custom 等价）时使用；否则不要生成 `v-hasPermi`。

### API

`src/api/<domain>/` + 统一 `request`；具名导出；URL 不写死域名；**路径与字段跟项目后端**，不默认若依。

### 挂菜单

| 已选方案 | 做法 |
|----------|------|
| `menu.static` | 写入前端路由/菜单配置 |
| `menu.backend` | 走后端菜单（或 sys 页配置）；`component` ↔ `views` 路径对齐 |
| `menu.custom` | 按用户约定 |

## 2. 新增扩展

查 [05-extension-modules.md](./05-extension-modules.md)，只建交付清单内文件。

## 3. 改接入方式（登录/菜单/权限）

回到 [04-scheme-choices.md](./04-scheme-choices.md) 重新确认，再改代码；不要在静态菜单项目里「顺手」加 getRouters。

## 4. 请求与错误

- 全局错误提示为默认。  
- Token / `isToken: false` / 401 登出：随鉴权方案存在。  
- 局部自行处理错误时用项目约定开关。

## 5. 列表习惯字段

与后端对齐；常见：`queryParams.pageNum/pageSize`、`total`、`loading`。

## 6. 样式

见 [08-theme-tokens.md](./08-theme-tokens.md)：只用 `var(--color-*)`；未点名不上 Tailwind/暗色。

## 7. 构建

```bash
pnpm install && pnpm dev
pnpm build
```

`ext.ops.*` 未点名不添加。

## 8. 提交前自检

- [ ] 未引入未选方案、未点名扩展  
- [ ] 命名符合 [02-naming.md](./02-naming.md)  
- [ ] 无错误套用若依 API（除非 `scheme.sys.ruoyi` / 用户明确）  
- [ ] 颜色走 token  
- [ ] 无密钥入库  
