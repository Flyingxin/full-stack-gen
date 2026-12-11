---
name: full-stack-gen
description: >-
  Orchestrates Vue3 web, Vue3 admin (sys), and NestJS backend: new products or
  iterating existing ones. For new work: stack pick (web/sys/both + mandatory
  API), Docker Desktop PostgreSQL+Redis, then codegen from sub-skills. For
  existing products: ask for frontend/backend paths, detect DB/Redis if needed,
  and prefer the old codebase conventions over new-product skill docs.   New apps
  must include Dockerfile and Dockerfile_test (test vs prod image build). After
  finish, ask product/UI whether to push remote (repo URL, user.name, user.email);
  if no permission, only notify. Use when
  全栈生成, 新产品, 维护旧项目, 迭代需求, web+后端, 后台+后端, Docker,
  Dockerfile, PostgreSQL, Redis, 项目地址, 推送仓库.
---

# full-stack-gen（全栈编排）

**先分模式（新产品 vs 已有产品）→ 再选型/要路径 → 检查基建 → 再改代码。**

本仓三套规范（**主要服务新产品**；已有产品仅作参考）：

| 代号 | 目录 | 角色 |
| ---- | ---- | ---- |
| web | [`vue3-frontend`](../vue3-frontend/README.md) | C 端 / Web 前端 |
| sys | [`vue3-sys-frontend`](../vue3-sys-frontend/README.md) | 管理后台前端 |
| api | [`nestjs-backend`](../nestjs-backend/README.md) | NestJS 后端（新产品必选） |

## 铁律

1. **先问模式**：新产品脚手架，还是维护/迭代已有产品；未说明则必问。  
2. **已有产品：旧代码规范 > 本仓 skill 文档**（见 [03-existing-project.md](./03-existing-project.md)）。  
3. **新产品：后端必选**；前端只 web / 只 sys / 两者，以用户为准，禁止擅自多生成。  
4. **新产品落盘硬约定**：工作区下先建**产品根目录**，其内前后端各自**独立文件夹**（见「产品根与目录命名」）；禁止揉成单仓单包。  
5. **基建**：涉及后端持久化则要有可用数据库（本套新产品默认 PostgreSQL）；Redis **仅在必须时**强门禁（新产品本地默认仍起 Redis 容器；已有产品按仓库实际依赖判定）。  
6. **缺啥先装/先要路径再写代码**：Docker、库、必须的 Redis、或已有产品的项目地址未齐时，先提示协助，确认后再动业务代码。  
7. 子 skill「未提及不做」对**新产品**仍有效；已有产品以仓库既有能力与用户点名需求为准。

## 模式分流（每次会话先走）

用户未说清时贴出：

```text
【工作模式】请选择：
  1) 新产品 / 从零脚手架
  2) 维护或迭代已有产品（在旧仓库上改需求）
确认前不生成、不改业务代码。
```

| 模式 | 下一步 |
| ---- | ------ |
| 1 新产品 | 下文「新产品工作流」 |
| 2 已有产品 | [03-existing-project.md](./03-existing-project.md)（要路径 → 检测 DB/Redis → **按旧规范迭代**） |

```text
收到需求
  → 模式？ 未说明则必问
  → [1] 产品名 → 栈选型 → 建目录 → Docker/PG/Redis → 子 skill 生成
  → [2] 索取前后端路径 → 探测工程与基建 → 旧代码优先 → 迭代
```

---

## 产品根与目录命名（新产品硬约定）

工作区（Cursor workspace）下生成**一个产品根目录**，其内各端**独立文件夹**，互不嵌套对方源码。

### 产品根目录名

| 情况 | 命名 |
| ---- | ---- |
| 用户提供了产品名 | 用产品名做根目录（建议转成文件系统安全名：去空格、宜用小写与连字符） |
| 用户未提供 | `full-stack-gen-001`、`full-stack-gen-002`…（扫描工作区已有 `full-stack-gen-<数字>`，取最大序号 +1，三位补零） |

未给产品名时先问一次；用户仍跳过再用序号默认名。

```text
【产品名】新产品将落在工作区下的独立根目录。
请提供产品名（将用作文件夹名）；不提供则使用 full-stack-gen-XXX（自动递增序号）。
```

### 产品根内固定子目录（按选型创建，未选不建）

```text
<workspace>/
└── <产品名或 full-stack-gen-XXX>/
    ├── docker-compose.dev.yml   # Postgres + Redis（产品根）
    ├── frontend/                # 客户端 Web 前端（选型 A / C）
    ├── frontend-admin/          # 管理后台前端（选型 B / C）
    └── backend/                 # NestJS 后端（始终）
```

| 子目录 | 含义 | 对应 skill | 何时创建 |
| ------ | ---- | ---------- | -------- |
| `frontend` | 客户端前端 | `vue3-frontend` | A 或 C |
| `frontend-admin` | 后台管理前端 | `vue3-sys-frontend` | B 或 C |
| `backend` | 后端 | `nestjs-backend` | **始终** |

- 三端各自独立工程（各自 `package.json` 等），**不要**把前端塞进 `backend/`，也不要共用一个前端包。  
- Nest 内部若有 `apps/web`、`apps/sys`，那是**后端 API 表面**，仍全部落在 `backend/` 内，与顶层 `frontend*` 不是同一层。  
- `docker-compose.dev.yml` 放在**产品根**（与三端并列），不要只写在 skill 仓根。

---

## 新产品工作流

```text
1. 产品名（或 full-stack-gen-XXX）
2. 栈选型（用户未说清则必问）
3. 在工作区创建产品根 + 按选型创建 frontend / frontend-admin / backend
4. 检查 Docker Desktop + Postgres + Redis
5. 缺失 → 提示下载 / 协助安装；compose 写入产品根并拉起
6. 按选型加载对应子 skill，在对应子目录内生成代码
7. 每个已创建的 frontend / frontend-admin / backend 写入 Dockerfile + Dockerfile_test（见 04）
8. 写入联调 env（DATABASE_URL / REDIS / 前端 API 基址）
```

### Step 1 — 栈选型

```text
【栈选型】本套件后端（NestJS）必选。请选择前端范围：
  A) Web 前端 + 后端          → frontend/ + backend/
  B) 管理后台前端 + 后端      → frontend-admin/ + backend/
  C) Web + 管理后台 + 后端    → frontend/ + frontend-admin/ + backend/
确认前不生成代码。
```

| 选择 | 产品根下目录 | 阅读 skill |
| ---- | ------------ | ---------- |
| A | `frontend` + `backend` | web + api |
| B | `frontend-admin` + `backend` | sys + api |
| C | `frontend` + `frontend-admin` + `backend` | web + sys + api |

| 前端选择 | Nest（均在 `backend/` 内） |
| -------- | -------------------------- |
| 仅 A | 至少 API 表面 `web`（可加 all-in-one） |
| 仅 B | 至少 API 表面 `sys` |
| C | `web` + `sys`（可加 all-in-one） |

细节见 nestjs `00` / `01`；矩阵见 [01-stack-matrix.md](./01-stack-matrix.md)。

### Step 2 — 本地基建门禁

**在落业务代码前**执行 [02-local-infra.md](./02-local-infra.md)：

1. 检测 Docker Desktop / `docker` CLI  
2. 无 → **停下来提示下载**，并协助安装（Windows 优先 `winget`）  
3. 有 → 在**产品根**写入 `docker-compose.dev.yml`（本 skill 模板）并拉起 **PostgreSQL + Redis**  
4. 健康检查通过后再继续生成  

```text
【本地基建缺失】
后端需要本机 PostgreSQL 与 Redis，本套件通过 Docker Desktop 运行。
当前缺失：<Docker Desktop / 引擎未启动 / postgres 容器 / redis 容器>
请先完成安装或启动；我可以继续帮你：
  1) 引导安装 Docker Desktop
  2) 在产品根写入 docker-compose 并拉起 postgres + redis
  3) 验证端口与连接串
装好/启动前我先不生成依赖数据库的业务代码。
```

### Step 3 — 按端生成（写入对应独立目录）

1. **始终**在 `<产品根>/backend/` 按 [`nestjs-backend/README.md`](../nestjs-backend/README.md) 生成。  
2. 若含客户端 → `<产品根>/frontend/` + [`vue3-frontend/README.md`](../vue3-frontend/README.md)。  
3. 若含管理端 → `<产品根>/frontend-admin/` + [`vue3-sys-frontend/README.md`](../vue3-sys-frontend/README.md)。  
4. 各端可选能力走各自 `00` / 方案问卷；**未点名不做**；**未选的子目录不创建**。  
5. **容器构建文件必写**（见 [04-app-images.md](./04-app-images.md)）：已创建的 `frontend` / `frontend-admin` / `backend` 各放 `Dockerfile`（生产）与 `Dockerfile_test`（测试），外加对应 `.dockerignore`、前端 `nginx/default.conf.template`、后端 `docker/entrypoint.sh`。从 `templates/app-images/` 复制后改 `APP`。管理端 skill 将 Docker 列为扩展的条款在新产品中不生效。

### Step 4 — 联调约定（最小）

- 后端：`HOST=0.0.0.0`（nestjs `03`）。  
- 前端：Vite `--host 0.0.0.0`。  
- `DATABASE_URL`、`REDIS_*` 指向产品根 compose（见 02）。  
- HTTP 成功体 `code=200`；Bearer + `client-type`（web `05` ↔ nestjs `04`）。

### Step 5 — 完成后询问是否推送仓库（必做）

生成或本轮迭代**收尾时**必须走 [05-push-remote.md](./05-push-remote.md)：询问产品/UI 是否推送到指定仓库；由其填写仓库链接、`user.name`、`user.email`。无推送权限则说明原因并停止推送，不强行操作。

---

## 已有产品工作流（摘要）

完整步骤与检测表见 [03-existing-project.md](./03-existing-project.md)。

1. **索取路径**（后端 + 本次涉及的前端）。  
2. **探测**工程、数据库；Redis **仅当必须**（代码/env/需求依赖）才门禁。  
3. 基建缺失 → 提示并协助；**优先复用项目已有 compose/连接串**，不强行换成新产品模板。  
4. **按旧仓库规范**实现需求；本仓 skill 只在旧项目无约定时作参考。  
5. 禁止为「对齐新产品文档」而重构无关代码。  
6. **收尾**同样走 [05-push-remote.md](./05-push-remote.md)（要不要推、链接 / name / email；无权限只提示）。

```text
【已有产品】请提供需要改动的项目本地路径：
  - 后端目录：
  - Web 前端目录：（没有则写「无」）
  - 管理后台前端目录：（没有则写「无」）
拿到路径前我先不改代码。
```

---

## 与子 skill 的边界

| 事项 | 谁说了算 |
| ---- | -------- |
| 新产品 vs 已有产品 | **本编排**（先问） |
| 已有产品的风格与结构 | **旧仓库代码**（最高优先） |
| 新产品生成 web / sys / 两者 | **本编排**（用户选择） |
| 新产品根名与 `frontend` / `frontend-admin` / `backend` | **本编排**（硬约定） |
| 新产品 Postgres+Redis 容器 | **本编排**（compose 在产品根） |
| 新产品各端测试/生产镜像 | **本编排**（[04](./04-app-images.md)，覆盖 sys「Docker 可选」） |
| 业务可选能力（SSE/WS/OSS/RBAC…） | 新产品：各子 skill `00`；已有：仓库 + 用户点名 |
| 管理端登录/菜单/权限方案 | 新产品：sys `04`；已有：跟旧实现 |

## 附加资源

- [01-stack-matrix.md](./01-stack-matrix.md) — 新产品选型矩阵  
- [02-local-infra.md](./02-local-infra.md) — Docker Desktop / Postgres / Redis  
- [03-existing-project.md](./03-existing-project.md) — 已有产品：路径、检测、旧规范优先  
- [04-app-images.md](./04-app-images.md) — 各端 `Dockerfile` / `Dockerfile_test`  
- [05-push-remote.md](./05-push-remote.md) — 完成后询问推送：链接 / name / email；无权限只提示  
- [templates/docker-compose.dev.yml](./templates/docker-compose.dev.yml) — 新产品复制到**产品根**（只含 Postgres + Redis）  
- [templates/app-images/](./templates/app-images/) — 复制进 `frontend` / `frontend-admin` / `backend`  
