# 09 业务模块脚手架规范（按需）

> 有业务功能时用本章搭模块。  
> **仅用户端 API** → 只建 `apps/web/src/<feature>/`。  
> **管理端 / OSS 直传 / 发布状态机** → 用户点名或确认架构扩展后再加。见 00。  
> **OSS 成熟实现**：[09a-oss-implementation.md](./09a-oss-implementation.md)。

## 目标

按需求裁剪的功能脚手架：默认用户侧；管理侧与上传为可选表面。

## 何时套用

- 任意独立业务能力（CRUD、查询、互动）→ 用「用户端目录」
- 另需运营配置 / 上下架 / RBAC → 再加「管理端」小节
- 另需文件直传 → 再加 OSS 小节

## 用户端目录（默认）

```text
apps/web/src/<feature>/
  <feature>.module.ts
  <feature>.controller.ts
  <feature>.service.ts
  <feature>-auth.guard.ts          # 可选
  dto/
```

## 管理端目录（可选）

仅当已批准 `apps/sys`：

```text
apps/sys/src/<feature>/
  <feature>.module.ts
  <feature>.controller.ts          # RequiresPermissions
```

**推荐**：领域 Service 放 web（或 libs），sys 只做权限与调用。  
`*-assets.service.ts` 仅在有对象存储需求时创建。

## 状态机（内容类默认）

```text
DRAFT ──publish──► PUBLISHED ──unpublish──► UNPUBLISHED
                      │
                      └──► 可回到 DRAFT（若业务允许，需明确）
```

- 用户端列表/详情默认只暴露 `PUBLISHED`
- 无物理删除或仅管理端软删；删除策略写进模块 README

## 用户端 API 模板

前缀：`/api/<feature>/<resources>`

| 方法 | 路径 | 鉴权 | 语义 |
| ---- | ---- | ---- | ---- |
| GET | `/` | Optional / 严格读守卫 | 分页列表 |
| GET | `/:id` | 同上 | 详情 |
| PUT | `/:id/<relation>` | 登录 | 幂等建立关系（如收藏） |
| DELETE | `/:id/<relation>` | 登录 | 幂等取消 |
| POST | `/:id/events` | 读守卫 | 计数字段（浏览等），强调幂等键 |

### 读守卫策略（三选一，模块内写死）

1. **必须登录**  
2. **Optional**：无 token 游客，有 token 则解析用户  
3. **严格**：无头游客；有头非法 → 401（不降级）

身份只来自 JWT，不接受 body 伪造 `userId`。

### 计数与幂等

- 展示计数可冗余在主表字段
- 明细表保留事件 / 关系，用于去重与审计
- 客户端传 `eventId`（或服务器生成 + 唯一约束）
- 时间窗口去重用 DB 时钟与事务/咨询锁，不默认依赖单机内存

## 管理端 API 模板（可选）

前缀：`/api/sys/<feature>/<resources>`  
无 `sys` 时跳过整节。

| 方法 | 路径 | 权限 action |
| ---- | ---- | ----------- |
| GET | `/` | `list` / `query` |
| GET | `/:id` | `list` 或 `edit` |
| GET | `/:id/stats` | `stats`（可选） |
| POST | `/` | `add` |
| PUT | `/:id` | `edit` |
| PUT | `/:id/status` | `publish` |
| POST | `/upload-signature` | `add` 或 `edit` |

权限码：`<domain>:<feature>:<action>`，并配置菜单 C + 按钮 F。

## 文件与直传（可选）

仅当需求包含上传 / OSS / MinIO 时：

1. 申请上传签名（限制 key 前缀、大小、MIME、过期）  
2. 浏览器直传对象存储  
3. 保存/发布前服务端 HEAD 校验  
4. 对外读用短时签名 URL；禁止持久缓存与日志打印签名链  

## 模块验收清单

- [ ] 用户端未发布不可见  
- [ ] 无权限管理员不能改  
- [ ] 权限按钮与角色绑定完成  
- [ ] 收藏/计数字段并发幂等  
- [ ] 迁移可重复执行；无业务种子强绑环境  
- [ ] 测试使用隔离数据库  

## 注意点

- 「API 就绪」≠「产品上线」：若依赖其它前端/网关仓，验收标准要分开写。
- 不要把运营后台字段原样暴露给用户端（如内部备注、未签名原链策略）。
- 模块名进入路由与权限词表后保持稳定。
