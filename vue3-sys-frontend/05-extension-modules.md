# 可扩展模块（EXTENSION）

扩展模块**默认不实现**。仅当需求点名（或命中触发词）时装配。  
**登录 / 菜单来源 / 权限 / 用户角色菜单管理**不在本表——见 [04-scheme-choices.md](./04-scheme-choices.md)。

---

## 使用方式

1. 先完成方案问卷（04）。  
2. 再对照本表模块 ID / 触发词。  
3. 只实现命中项；不要整组「系统管理」「监控」打包生成。

---

## A. 系统管理扩展（非 RBAC 三件套）

用户 / 角色 / 菜单配置页由 **`scheme.sys.*`** 决定，不在此表。

| 模块 ID | 触发词（示例） | 交付清单 |
|---------|----------------|----------|
| `ext.system.dept` | 部门、组织架构、dept | `views/system/dept` + api |
| `ext.system.post` | 岗位、职务、post | `views/system/post` + api |
| `ext.system.dict` | 字典、dict | `views/system/dict` + api + 可选 DictTag / dict store |
| `ext.system.config` | 参数配置、config | `views/system/config` + api |
| `ext.system.notice` | 通知、公告、notice | `views/system/notice` + api |

仅说「系统管理」：先问是 `scheme.sys` 还是上表某一项，**禁止**默认生成若依全套。

---

## B. 布局与体验扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.layout.tagsView` | 多页签、TagsView | tagsView store + 组件 + keep-alive |
| `ext.layout.topNav` | 顶栏菜单、TopNav | TopNav + 开关 |
| `ext.layout.settings` | 布局设置、运行时换肤 | Settings；改色写回 `--color-*`（见 08） |
| `ext.layout.watermark` | 水印 | Layout 水印 |
| `ext.layout.search` | 菜单搜索 | HeaderSearch |
| `ext.layout.screenfull` | 全屏 | Screenfull |

---

## C. 监控与运维扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.monitor.online` | 在线用户 | views + api |
| `ext.monitor.operlog` | 操作日志 | views + api |
| `ext.monitor.logininfor` | 登录日志 | views + api |
| `ext.monitor.job` | 定时任务、Quartz、cron 调度 | 原则 [09](./09-monitor-job.md) → 实现 [09a](./09a-monitor-job-implementation.md)（按片段生成，先补全范围） |
| `ext.monitor.server` | 服务监控 | views + api |
| `ext.monitor.cache` | 缓存监控 | views + api |
| `ext.monitor.druid` | Druid | 内嵌或外链 |

「要监控」未指明子项 → 先确认；或只做操作日志+登录日志并声明其余未做。

---

## D. 开发者工具扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.tool.gen` | 代码生成 | views/tool/gen + api |
| `ext.tool.swagger` | Swagger | 内嵌或外链 |
| `ext.tool.formBuilder` | 表单设计器 | 依赖与页面（需确认体积） |

---

## E. 通用组件扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.comp.upload` | 上传、OSS | Upload 组件 + 必要时 oss api |
| `ext.comp.editor` | 富文本 | Editor |
| `ext.comp.table` | 封装表格、Handsontable | 点名再上 |
| `ext.comp.print` | 打印、hiprint | Print 相关 |
| `ext.comp.excel` | 导出 Excel | 导出工具 |
| `ext.comp.cron` | Cron | Crontab |
| `ext.comp.cropper` | 裁剪 | cropper |

---

## F. 登录附加能力（依赖已选鉴权方案）

仅在已选 `scheme.auth.simple|profile|rbac|custom` 后按需追加：

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.auth.captcha` | 验证码 | 登录页验证码 + 用户指定的接口 |
| `ext.auth.register` | 注册 | 注册页 + 路由放行 |
| `ext.auth.remember` | 记住密码 | 本地回填（可选加密） |
| `ext.auth.rsa` | RSA | 明确传输加密还是仅记住密码 |

接口路径跟**用户方案**，不默认 `/captchaImage`。

---

## G. 业务域扩展

```text
views/<domain>/...
api/<domain>/...
```

| 规则 | 说明 |
|------|------|
| 触发 | PRD / 用户点名某业务 |
| 菜单怎么挂 | 跟随 `scheme.menu.*`（静态表 or 后端菜单 or custom） |
| 按钮权限 | 仅当 `scheme.perm.button`（或 custom 等价）时加指令与权限码 |
| 禁止 | 复制参考项目其它业务域 |

---

## H. 样式扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.style.tailwind` | Tailwind | config；colors → `var(--color-*)` |
| `ext.style.dark` | 暗色模式 | 覆盖同一套 `--color-*` |

---

## I. 工程与部署扩展

| 模块 ID | 触发词 | 交付清单 |
|---------|--------|----------|
| `ext.ops.docker` | 单独给旧后台补镜像 | 使用编排 `04` 模板。全栈新产品已必交付，不要等用户再说一次「Docker」 |
| `ext.ops.staging` | staging | `.env.staging` |
| `ext.ops.compress` | gzip | 压缩插件 |
| `ext.ops.proxy` | 本地代理 | vite proxy |

---

## 依赖提示

| 若启用 | 通常需要 |
|--------|----------|
| `ext.auth.*` | 已选非 `scheme.auth.none` |
| `ext.system.*` | 按项目接口；不隐含 `scheme.sys.ruoyi` |
| `ext.layout.*` / `ext.style.*` | CORE 布局或主题 token |
| 业务域 | CORE + 已选菜单方案 |
| 监控 | CORE；是否登录随鉴权方案 |
