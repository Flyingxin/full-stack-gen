# 生成与实现策略

先 **CORE** → 再 **方案问卷** → 再 **扩展**。未选方案、未点名扩展 → **不生成**。

## 1. 总则

1. 默认只交付 [03-core-modules.md](./03-core-modules.md)。  
2. 登录 / 菜单 / 权限 / 系统管理页 → 必须先走 [04-scheme-choices.md](./04-scheme-choices.md)。  
3. 扩展 → [05-extension-modules.md](./05-extension-modules.md) 点名才做；有 **原则章 + \*a 实现章** 的（如定时任务 09/09a）按实现章片段生成成熟代码，而非抄接口路由表。  
4. 禁止「参考本仓库就整仓拷贝」。  
5. 用户方案不在规范表内（custom）→ **禁止**套用若依式 `/login`、`/getInfo`、`/getRouters`、`views/system/user|role|menu` 接口与页面模板。  
6. 宁缺毋滥；范围外先问。

## 2. 决策流程

```mermaid
flowchart TD
  A[收到需求] --> B{新后台/大改接入?}
  B -->|是| C[贴方案问卷 + 主题配色表单]
  C --> D{用户已选 1-4?}
  D -->|否| E[只交付 CORE + 等待选择]
  D -->|是| F[CORE + 按 scheme.* 最小实现]
  B -->|否| G[现有项目上改]
  F --> H{点名扩展?}
  G --> H
  H -->|否| I[停止]
  H -->|是| J[仅命中的 ext.*]
  J --> K[回复：已选方案 / 已实现 / 未实现]
```

## 3. 需求解析

| 用户说法 | 行为 |
|----------|------|
| 「搭一个管理后台」 | **先问卷 + 主题配色表单**；未答完只做 CORE + 主题默认/已填自适应 |
| 「改主题色 / 换品牌色」 | 贴 08 配色表单；未填项自适应，勿整表覆盖用户未改字段 |
| 「不要权限，菜单前端写死」 | `auth` 再确认 + `menu.static` + `perm.none` + `sys.none` |
| 「跟若依一样」 | 问卷中选 rbac + backend + button + sys.ruoyi；**仍不**自动加监控/字典等扩展 |
| 「我们自己有鉴权协议」 | 全部按 custom；要文档/字段，不抄本仓 API |
| 「只要登录不要角色」 | `auth.simple|profile` + 菜单方案另选 + 无 button + 无 sys.ruoyi |
| 「加订单页」 | 业务域扩展；菜单挂载方式跟已选 `scheme.menu.*` |
| 「上 Tailwind / 暗色」 | 对应 `ext.style.*` |
| 「要定时任务 / Quartz」 | 先按 09 提示补全范围 → 确认后按 [09a](./09a-monitor-job-implementation.md) 生成；自有 API 只换映射，保留确认/回滚/loading |
| 未提打印/监控/部门… | 不生成 |

模糊词：

- 「要权限」→ 问清是路由级还是按钮级，是否要系统管理页。  
- 「系统管理」→ 问 `scheme.sys` vs `ext.system.dept/dict/...`。

## 4. 白名单 / 黑名单

### 默认白名单（问卷前）

- 工程壳、`layout` 最小壳、基础 `router`（首页/404）  
- `utils/request`（无强制 Token 逻辑亦可）  
- `store/modules/app`、主题 token、Pagination / 图标  
- `views/index`、404、`.env.*`、docs  

### 仅方案选中后可进白名单

| 方案 | 可生成 |
|------|--------|
| `auth.*` 非 none | 登录页、token 工具、请求头、必要守卫 |
| `menu.static` | 本地菜单/路由表 |
| `menu.backend` | 菜单 API 封装 + 映射（契约来自用户或明确选 ruoyi 形） |
| `perm.button` | 权限指令/工具 |
| `sys.ruoyi` | user/role/menu 页与匹配 API |
| `sys.custom` | 仅用户描述的页面与接口 |

### 黑名单（未点名 / 未选方案）

- 任意 `views/system/**`、`views/monitor/**`、`views/tool/**`  
- 业务域样板、重型组件、Tailwind/暗色…  
- 全栈新产品的 `Dockerfile` / `Dockerfile_test` **不在黑名单**（编排 04 必写）  
- 擅自添加的若依接口客户端  
- 业务魔法 HEX  

## 5. AI 每次自检

- [ ] 是否已完成或粘贴方案问卷？未完成则未生成鉴权/菜单/权限/系统管理代码  
- [ ] custom 方案是否避免了本仓 API 默认契约？  
- [ ] 是否只动 CORE + 已选 scheme + 点名 ext？  
- [ ] 主题：已贴配色表单；未填项已自适应或整表 EP 默认？  
- [ ] 回复是否列出：`方案` / `已实现` / `未实现`？

```text
方案：auth=… menu=… perm=… sys=…
已实现：CORE + …
未实现：…
```

## 6. 反例

| 反例 | 问题 |
|------|------|
| 未问卷就生成 getRouters + v-hasPermi + 系统三页 | 把可选方案当成必备 |
| 用户说菜单前端写死，仍对接 getRouters | 无视选择 |
| 用户说自有协议，仍抄 `/getInfo` 字段 | 错误契约 |
| 初始化带上全部 monitor | 违反按需 |

## 7. 优先级

冲突时：**问卷选择 > 本策略 > 扩展表 > 参考仓库实现**。
