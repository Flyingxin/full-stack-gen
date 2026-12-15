# 04 应用镜像（测试 / 生产）

产品根的 `docker-compose.dev.yml` 只跑本地 PostgreSQL 与 Redis。  
**每个已创建的应用目录还要有自己的构建文件**，方便以后直接让 AI 打测试镜像或生产镜像。

## 硬约定

凡新产品里创建了的目录，生成结束前必须落盘（未选的端不建、也不写这些文件）：

| 目录 | 必须有 |
| ---- | ------ |
| `frontend/` | `Dockerfile`、`Dockerfile_test`、`.dockerignore`、`nginx/default.conf.template` |
| `frontend-admin/` | 同上 |
| `backend/` | `Dockerfile`、`Dockerfile_test`、`.dockerignore`、`docker/entrypoint.sh` |

管理端 skill 把 Docker 标成扩展、黑名单。**新产品以本文件为准，那条不生效。**

模板在 [`templates/app-images/`](./templates/app-images/)。按下面改名复制，再改镜像标签注释和后端 `APP`。

| 模板 | 落到 |
| ---- | ---- |
| `frontend.Dockerfile` | `frontend/Dockerfile` 与 `frontend-admin/Dockerfile` |
| `frontend.Dockerfile_test` | 对应目录的 `Dockerfile_test` |
| `frontend.dockerignore` | 对应目录的 `.dockerignore` |
| `frontend.nginx.conf.template` | 对应目录的 `nginx/default.conf.template` |
| `backend.Dockerfile` | `backend/Dockerfile` |
| `backend.Dockerfile_test` | `backend/Dockerfile_test` |
| `backend.dockerignore` | `backend/.dockerignore` |
| `backend.entrypoint.sh` | `backend/docker/entrypoint.sh` |

## 两份 Dockerfile 的分工

| 文件 | 环境 | 前端构建 | 后端 |
| ---- | ---- | -------- | ---- |
| `Dockerfile` | 生产 | `pnpm build`（`.env.production`） | `NODE_ENV=production` |
| `Dockerfile_test` | 测试 | `pnpm build:test`（`.env.test`） | `NODE_ENV=test` |

禁止只留一份 Dockerfile、靠改命令区分测试和生产。

前端 `package.json` 必须有 `build` 与 `build:test`（`vite build --mode test`），并提供 `env/.env.test` 或根目录 `.env.test`（与该前端既有 env 位置一致）。生产构建读 `.env.production`。接口基址用构建期的 `VITE_*`；默认 `/api`，容器里 nginx 把 `/api/` 反代到 `API_UPSTREAM`（默认 `http://backend:3000`，运行时用 `-e` 覆盖）。

后端：

- `package.json` 的 `build` 构建实际入口工程。  
- `APP` 与 nest-cli 工程名一致：有 `all-in-one` 用它，否则 `web` 或 `sys`。两份 Dockerfile 的 `APP` 相同。  
- 入口文件：`dist/<APP>/src/main.js`（`root: apps`，`rootDir: apps`，`outDir: dist`）。若生成结果的产物路径不同，改 entrypoint，不要留着打不开的默认路径。  
- `prisma` CLI 留在镜像里（不要 `pnpm prune --prod` 把 CLI 剪掉）。启动先 `migrate deploy` 再起进程。  
- `.dockerignore` 排除 `*.env`。`DATABASE_URL`、`REDIS_*`、JWT 等在 `docker run` / 编排时注入，不写进镜像。

## 以后让 AI 构建时可以说

```text
在 frontend-admin 打测试镜像：
  docker build -f Dockerfile_test -t <产品>-admin:test .
在 backend 打生产镜像：
  docker build -f Dockerfile -t <产品>-api:prod .
```

运行时再补连接串与 `API_UPSTREAM`，不要把密码写进 Dockerfile。
