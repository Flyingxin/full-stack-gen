# 03 开发与部署规范（必备）

## 目标

统一本地启动、环境、数据库变更与构建。  
**环境变量与依赖只添加当前已批准能力所需项**（见 00）。

## 工具链基线

| 项 | 属性 | 建议 |
| -- | ---- | ---- |
| 包管理 | 必备 | pnpm（锁文件入库） |
| 运行时 | 必备 | Node **24**（与 Dockerfile `node:24-alpine` 对齐） |
| 框架 | 必备 | NestJS 10.x |
| ORM | 必备 | Prisma（或团队统一的单一 ORM） |
| 语言 | 必备 | TypeScript |
| 队列 Bull | 可选 | 仅异步需求触发时引入 |

## 环境文件

- 命名：``.${NODE_ENV}.env``（例：`.development.env`）
- 启动时由 `dotenv` / ConfigModule 加载
- **禁止**把密钥写入 README、规范正文、提交说明
- 分类管理 KEY（值不进文档）：

| 类别 | 属性 | 示例 KEY 模式 |
| ---- | ---- | ------------- |
| 运行时 | 必备 | `PORT` `HOST` `NODE_ENV` `API_DOMAIN` |
| 主库 | 必备 | `DATABASE_URL`（PostgreSQL） |
| Redis 连接 | 必备（基建） | `REDIS_HOST` `REDIS_PORT`（及团队统一的密码项） |
| 用户 JWT | 条件 | `JWT_*`（有登录才配） |
| 旁库 | 可选 | `<DOMAIN>_DATABASE_URL` |
| 队列 / WS Redis | 可选 | `BULL_REDIS_*` `SOCKET_IO_EMITTER_REDIS_*`（与缓存分离时） |
| 管理 JWT | 可选 | `SYS_JWT_*` |
| 存储 | 可选 | `ALI_OSS_*` / `MINIO_*` / `STORAGE_*` |
| 开关 | 可选 | `ENABLE_QUEUE` 等 |
| 三方 | 可选 | 支付、短信、AI、APM、Webhook… |

## 标准脚本命名

| 脚本 | 行为 |
| ---- | ---- |
| `start:dev <app>` | SWC watch 启动指定工程 |
| `db:g` | 生成主库 Client |
| `db:g:<side>` | 生成旁库 Client |
| `db:d` | migrate deploy（开发 env） |
| `db:m` | migrate dev（需带 migration 名） |
| `start:migrate:prod` / `:test` | 先 migrate 再启动 |

数据库变更流程：

1. 改 schema  
2. 生成 migration  
3. 本地 `deploy` 验证  
4. 需要时 `generate` Client  
5. 再启动应用  

改 enum / 模型后忘记 generate，视为未完成变更。

## 本地中间件（PostgreSQL + Redis / Docker）

全栈编排要求：用 **Docker Desktop** 跑本地 Postgres 与 Redis，再启动 Nest。

1. 无 Docker → 按 [`full-stack-gen/02-local-infra.md`](../full-stack-gen/02-local-infra.md) 提示安装并协助配置。  
2. 项目根使用 `docker-compose.dev.yml`（模板在编排 skill `templates/`）：

```bash
docker compose -f docker-compose.dev.yml up -d
```

3. `.development.env` 最小连接（密码/端口以 compose 为准）：

```env
DATABASE_URL=postgresql://app:app@127.0.0.1:5432/app?schema=public
REDIS_HOST=127.0.0.1
REDIS_PORT=6379
```

主库 KEY `DATABASE_URL` 为必备；`REDIS_*` 为基建必备连接项。业务 Redis 模块是否加载仍按 00。

## 本地最小启动步骤

```bash
docker compose -f docker-compose.dev.yml up -d   # Postgres + Redis
pnpm install
# 配置 .development.env（含 HOST / PORT / DATABASE_URL / REDIS_*，见上节与下节）
pnpm db:g
pnpm start:dev all-in-one   # 或 web / sys，按已选表面
```

## 局域网启动（必备本地开发项）

本地开发必须支持**同一局域网内其它设备**访问（真机、同事电脑、局域网前端），不能只绑 `127.0.0.1`。

### 环境变量

```env
# .development.env
HOST=0.0.0.0
PORT=3000
```

| KEY | 必备值（开发） | 说明 |
| --- | -------------- | ---- |
| `HOST` | `0.0.0.0` | 监听所有网卡，允许局域网访问 |
| `PORT` | 如 `3000` | HTTP 端口；防火墙需放行 |

生产可仍用 `0.0.0.0`（容器常见）或由编排注入；**开发环境不得默认只监听 localhost**。

### main.ts 契约

```ts
const port = Number(configService.get('PORT') ?? process.env.PORT ?? 3000);
const host = configService.get('HOST') ?? process.env.HOST ?? '0.0.0.0';
await app.listen(port, host);
console.info(`server listening on http://${host}:${port}`);
```

- Nest：`app.listen(port, host)` 第二参为绑定地址。  
- 同时 `app.enableCors()`（或按前端源配置白名单），否则局域网浏览器跨域会失败。  
- 若有 TCP microservice，transport 同样绑 `0.0.0.0`（与现仓一致）。

### 联调怎么访问

1. 本机：`http://127.0.0.1:<PORT>/api/...`  
2. 局域网：查本机 IP（如 `ipconfig` / `ip addr`）→ `http://192.168.x.x:<PORT>/api/...`  
3. 前端 `.env` 的 API 基址在真机调试时改为该局域网 IP，不要写死 `localhost`。

### 注意点

- Windows 首次监听可能被防火墙拦截：放行 Node 或对应端口。  
- 公司网络隔离 / 访客 Wi‑Fi 可能导致互访失败，换同一网段后再试。  
- 不要把内网 IP、密钥写进提交的文档正文；规范只固定 `HOST=0.0.0.0` 约定。

## Docker 规范（必备）

新产品在 `backend/` 落盘两份构建文件，模板与复制规则见编排 [04-app-images.md](../full-stack-gen/04-app-images.md)。不要只写在清单里。

| 文件 | 用途 |
| ---- | ---- |
| `Dockerfile` | 生产。`NODE_ENV=production`，启动前 `prisma migrate deploy` |
| `Dockerfile_test` | 测试。`NODE_ENV=test`，其余与生产相同 |
| `docker/entrypoint.sh` | `migrate deploy` 后 `node dist/<APP>/src/main.js` |
| `.dockerignore` | 排除 `node_modules`、`dist`、`*.env` |

要求：

- `APP` 用实际入口：有 `all-in-one` 用它，否则 `web` 或 `sys`。两份 Dockerfile 的 `APP` 相同。  
- 产物路径按本套 nest 布局：`dist/<APP>/src/main.js`。对不上就改 entrypoint。  
- 时区 `Asia/Shanghai`。镜像内 `HOST=0.0.0.0`。  
- `prisma` schema / migrations 打进镜像；运行阶段保留 prisma CLI，不要 prune 掉。  
- 密钥用运行时环境变量注入，不写入 Dockerfile。  
- 文档站镜像仅在用户点名要文档站点时另做，不替代上面两份。

## 测试数据隔离

- 集成测试使用**独立**数据库 URL
- 禁止测试清空逻辑连接开发/测试/生产业务库
- 需要写权限的 E2E 使用可销毁库或容器

## 注意点

- **本地必须按「局域网启动」配置 `HOST=0.0.0.0`**，并在 `listen` 时传入 host。  
- Windows 下 shell 脚本提供 Git Bash/WSL 说明，或提供 node 等价命令。  
- 锁文件冲突用包管理器解决，禁止手改 lock 核心内容。  
- `NODE_ENV` 拼写错误会导致加载错 env，启动检查里可打印「已加载文件名」（不要打印值）。
