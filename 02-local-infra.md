# 02 本地基建：Docker Desktop + PostgreSQL + Redis

**新产品**：后端必选 ⇒ 本机必须能连上 **PostgreSQL + Redis**；二者默认跑在 **Docker Desktop** 容器里。  
**已有产品**：优先用仓库已有 compose / 连接串；数据库几乎总要可达；**Redis 仅在项目或需求必须时**门禁（见 [03-existing-project.md](./03-existing-project.md)）。不要覆盖旧项目密码与端口，除非用户同意。

## 门禁顺序

```text
检测 Docker CLI / 引擎
  → 无 Docker Desktop → 提示下载并协助安装 → 等用户装完并启动
  → 有但引擎未开 → 提示打开 Docker Desktop，轮询至 docker info 成功
  → 引擎可用 → 写入/复用 docker-compose.dev.yml → up -d
  → 健康检查（pg_isready / redis-cli ping）通过 → 才生成依赖库的代码
```

## 1. 检测

在项目根或用户机执行（Windows PowerShell 可用同等命令）：

```bash
docker --version
docker info
docker compose version
```

| 结果 | 动作 |
| ---- | ---- |
| 命令不存在 | 视为未装 Docker Desktop → 走「安装」 |
| `docker info` 失败（引擎未运行） | 提示用户打开 Docker Desktop，等待就绪后再继续 |
| 成功 | 进入 compose 拉起 |

## 2. 未安装时：提示 + 协助安装

### 对用户说清

```text
【需要安装 Docker Desktop】
本地后端依赖容器内的 PostgreSQL 与 Redis。
请先安装并启动 Docker Desktop：
  - 官网：https://www.docker.com/products/docker-desktop/
  - Windows 也可用 winget（我可代跑）
安装完成后打开 Docker Desktop，托盘图标就绪后再告诉我「已装好」。
```

### Agent 可代跑（Windows）

优先：

```powershell
winget install -e --id Docker.DockerDesktop
```

若 winget 不可用：用浏览器打开官网下载页，或 `Start-Process` 打开  
`https://www.docker.com/products/docker-desktop/`，并说明需管理员权限、安装后可能要注销/重启。

安装后：

1. 请用户**手动启动** Docker Desktop（首次需接受协议）。  
2. 轮询 `docker info` 直至成功（可间隔数秒，勿死循环过久；超时再请用户确认）。  
3. 不要在引擎未就绪时执行 `compose up`。

### macOS / Linux

- macOS：提示 App Store / 官网 Docker Desktop；或告知用户已装则直接 `docker info`。  
- Linux：若已是 Docker Engine + Compose 插件且能跑容器，可视为满足，无需强装 Desktop。

## 3. Compose 模板

此文件**只**提供本地 Postgres 与 Redis。应用自己的测试/生产镜像见 [04-app-images.md](./04-app-images.md)，写在 `frontend` / `frontend-admin` / `backend` 里面，不要塞进这份 compose。

将本 skill 的 [`templates/docker-compose.dev.yml`](./templates/docker-compose.dev.yml) **复制到新产品根目录**（与 `frontend` / `frontend-admin` / `backend` 并列）为 `docker-compose.dev.yml`。已有产品则复用其仓库已有 compose，勿重复端口冲突、勿擅自改旧密码。

默认：

| 服务 | 镜像建议 | 宿主端口 | 容器端口 | 说明 |
| ---- | -------- | -------- | -------- | ---- |
| postgres | `postgres:16-alpine` | `5432` | `5432` | 用户/库/密码见 compose |
| redis | `redis:7-alpine` | `6379` | `6379` | 无密码（仅本地） |

拉起：

```bash
docker compose -f docker-compose.dev.yml up -d
docker compose -f docker-compose.dev.yml ps
```

健康检查示例：

```bash
docker compose -f docker-compose.dev.yml exec -T postgres pg_isready -U app -d app
docker compose -f docker-compose.dev.yml exec -T redis redis-cli ping
```

期望：`pg_isready` 接受连接；Redis 返回 `PONG`。

## 4. 写入后端 env（生成时）

开发 env（如 `.development.env`）最小项：

```env
HOST=0.0.0.0
PORT=3000
DATABASE_URL=postgresql://app:app@127.0.0.1:5432/app?schema=public
REDIS_HOST=127.0.0.1
REDIS_PORT=6379
```

- 密钥/密码勿写进 skill 正文以外的公开文档提交说明。  
- 若用户改了 compose 密码/端口，以实际为准同步 env。  
- 业务是否启用 Redis 模块仍按 nestjs `00`；**连接信息先备好**。

## 5. 常见问题

| 现象 | 处理 |
| ---- | ---- |
| 端口 5432/6379 占用 | 改 compose 宿主端口，并同步 `DATABASE_URL` / `REDIS_PORT` |
| WSL2 / 虚拟化未开 | 按 Docker Desktop 报错引导开启 |
| 公司代理拉不动镜像 | 配置镜像加速或请用户提供可达 registry |
| 容器 Up 但业务连不上 | 查绑定是否 `127.0.0.1`、防火墙、URL 用户密码是否一致 |

## 6. 完成标准（再写业务代码）

- [ ] `docker info` 成功  
- [ ] postgres、redis 容器 running  
- [ ] `pg_isready` / `PONG` 通过  
- [ ] 后端 env 已指向上述地址  
- [ ] 栈选型 A/B/C 已确认  
