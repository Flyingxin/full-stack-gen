# full-stack-gen

Cursor Agent Skill：按约定生成或迭代 **Vue3 Web / 管理后台 + NestJS** 全栈工程。

本仓不是要单独安装的 IDE 插件，而是放在工作区 `.cursor/skills/` 里的规范与模板。用 Cursor 打开本仓库（或拷贝 skill 到目标项目）后，在 Agent 对话里说出需求即可触发。

## 本地怎么用

1. 用 Cursor 打开本仓库根目录（或把下方 skill 目录拷进目标项目的 `.cursor/skills/`）。  
2. 打开 **Agent** 对话（不要只当普通问答）。  
3. 说清意图，尽量带上 skill 名或触发词，例如：

```text
按 full-stack-gen 做新产品：图书借阅，Web + 管理后台 + 后端
```

```text
维护已有产品，后端在 D:\apps\shop-api，管理后台在 D:\apps\shop-admin，给订单列表加导出
```

常见触发词：`全栈生成`、`新产品`、`维护旧项目`、`web+后端`、`后台+后端`、`Dockerfile`、`PostgreSQL`、`Redis`。

Agent 入口见 [`.cursor/AGENTS.md`](.cursor/AGENTS.md)；编排正文见 [`.cursor/skills/full-stack-gen/SKILL.md`](.cursor/skills/full-stack-gen/SKILL.md)。

### 在别的项目里用

把下面整包拷到目标仓库（路径保持相对关系，编排会按相对路径读子 skill）：

| 拷贝内容 | 说明 |
| -------- | ---- |
| `.cursor/skills/full-stack-gen/` | 编排 |
| `.cursor/skills/vue3-frontend/` | Web 前端规范 |
| `.cursor/skills/vue3-sys-frontend/` | 管理后台规范 |
| `.cursor/skills/nestjs-backend/` | NestJS 后端规范 |
| `.cursor/AGENTS.md` | Agent 入口 |

或放到个人目录 `~/.cursor/skills/`（Windows 一般为 `C:\Users\<你>\.cursor\skills\`），四个 skill 目录需一起放，不要放进 `skills-cursor`（那是 Cursor 内置目录）。

## 会做什么

### 工作模式（每次先确认）

| 模式 | 行为 |
| ---- | ---- |
| 新产品 | 问产品名与前端范围 → 建独立目录 → Docker 拉起 PostgreSQL + Redis → 按子 skill 生成代码与镜像文件 |
| 已有产品 | 先要前后端路径 → 检测库 / 必要 Redis → **旧仓库规范优先**，再改需求 |
| 收尾推送 | 做完后询问是否推远程；产品/UI 填仓库链接、name、email；无权限只提示 |

### 新产品目录约定

```text
<工作区>/<产品名或 full-stack-gen-XXX>/
├── docker-compose.dev.yml   # 仅本地 Postgres + Redis
├── frontend/                # 选型含 Web 时
├── frontend-admin/          # 选型含管理端时
└── backend/                 # 始终；NestJS
```

前端范围三选一（后端必选）：

- A：`frontend` + `backend`
- B：`frontend-admin` + `backend`
- C：三者都有

未选的端不创建目录。

### 各端必备镜像文件

产品根 compose **不替代**应用镜像。每个已创建的端会带：

- `Dockerfile`（生产）
- `Dockerfile_test`（测试）
- 前端另含 `nginx/`；后端另含 `docker/entrypoint.sh`

运行时 Node 基线：**24**（镜像模板为 `node:24-alpine`）。

以后上测试 / 生产可在对应目录让 AI 执行，例如：

```bash
docker build -f Dockerfile_test -t <产品>-admin:test .
docker build -f Dockerfile -t <产品>-api:prod .
```

### 主题色

新建前端或用户说「改主题色 / 换品牌色」时，Agent 会贴**主题配色表单**供自填 HEX。  
已填用你的值；未填走自适应（主色推梯度，其余 Element Plus 默认）；整表跳过则整表 EP 默认。

## 文档地图

| 文档 | 用途 |
| ---- | ---- |
| [`产品经理-能力与提示词.md`](./产品经理-能力与提示词.md) | **产品经理**：能力边界 + 可复制提示词 |
| [`.cursor/AGENTS.md`](.cursor/AGENTS.md) | Agent 总入口 |
| [`full-stack-gen/SKILL.md`](.cursor/skills/full-stack-gen/SKILL.md) | 编排铁律与工作流 |
| [`01-stack-matrix.md`](.cursor/skills/full-stack-gen/01-stack-matrix.md) | 选型矩阵 |
| [`02-local-infra.md`](.cursor/skills/full-stack-gen/02-local-infra.md) | Docker Desktop / PG / Redis |
| [`03-existing-project.md`](.cursor/skills/full-stack-gen/03-existing-project.md) | 维护已有产品 |
| [`04-app-images.md`](.cursor/skills/full-stack-gen/04-app-images.md) | 各端 Dockerfile 约定 |
| [`05-push-remote.md`](.cursor/skills/full-stack-gen/05-push-remote.md) | 完成后询问推送远程 |
| [`vue3-frontend`](.cursor/skills/vue3-frontend/README.md) | Web 前端 |
| [`vue3-sys-frontend`](.cursor/skills/vue3-sys-frontend/README.md) | 管理后台 |
| [`nestjs-backend`](.cursor/skills/nestjs-backend/README.md) | NestJS 后端 |

## 本地基建（新产品）

- 需要本机 **Docker Desktop**（或等价 Docker 引擎）。  
- 产品根 `docker-compose.dev.yml` 拉起 PostgreSQL + Redis。  
- 后端开发 env 指向 `127.0.0.1` 上的库与 Redis；应用镜像的密钥在运行时注入，不写进 Dockerfile。

## 注意

- 这不是 VS Code / Cursor 扩展市场插件；没有单独的「安装插件」步骤。  
- 触发依赖工作区是否含有本套 `.cursor/skills`，以及说法是否命中 skill 描述。说法太泛、且工作区不是本仓时，Agent 可能不会读到本规范。  
- 已有产品迭代时，以旧代码为准，不要为对齐本文档而大改无关结构。
