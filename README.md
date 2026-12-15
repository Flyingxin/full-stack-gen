# full-stack-gen

Codex Skill：按约定生成或迭代 **Vue3 Web / 管理后台 + NestJS** 全栈工程。

## 目录结构（Codex 可识别）

仓库根保留 `AGENTS.md`（Codex 每次自动加载）。四个 skill 放在 `.agents/skills/<name>/`，每个目录里有 `SKILL.md`。Codex 从当前目录向上扫描到仓库根，读取这一层。

```text
full-stack-gen/
├── AGENTS.md
├── README.md
├── 产品经理-能力与提示词.md
└── .agents/
    └── skills/
        ├── full-stack-gen/           # 编排入口 SKILL.md、01–05、templates/
        ├── vue3-frontend/            # Web 前端规范
        ├── vue3-sys-frontend/        # 管理后台规范
        └── nestjs-backend/           # NestJS 后端规范
```

| 安装位置 | 作用 |
| --- | --- |
| 本仓库 `.agents/skills/` | 在本仓库里打开 Codex 即可发现，不必再拷贝 |
| `~/.agents/skills/<name>/` | 个人技能，换仓库也能用（联接到本仓对应 skill 目录） |

### 手动安装（换机器，装到用户目录）

```powershell
$src = "C:\userData\me\auto-dev-process\full-stack-gen\.agents\skills"
$dst = "$env:USERPROFILE\.agents\skills"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
foreach ($n in @("full-stack-gen","vue3-frontend","vue3-sys-frontend","nestjs-backend")) {
  $target = Join-Path $src $n
  $link = Join-Path $dst $n
  if (Test-Path $link) { Remove-Item -Recurse -Force $link }
  cmd /c "mklink /J `"$link`" `"$target`""
}
```

在本仓库根目录直接使用时，跳过上面的联接。

## 本地怎么用

1. 用 Codex 打开本仓库根目录（技能已在 `.agents/skills`）。若 Codex 开在别的仓库，先完成上面的用户目录安装。  
2. 说清意图，尽量带上 skill 名或触发词，例如：

```text
按 full-stack-gen 做新产品：图书借阅，Web + 管理后台 + 后端
```

```text
维护已有产品，后端在 D:\apps\shop-api，管理后台在 D:\apps\shop-admin，给订单列表加导出
```

常见触发词：`全栈生成`、`新产品`、`维护旧项目`、`web+后端`、`后台+后端`、`Dockerfile`、`PostgreSQL`、`Redis`、`项目地址`、`推送仓库`。

入口见 [`AGENTS.md`](./AGENTS.md)；编排正文见 [`.agents/skills/full-stack-gen/SKILL.md`](./.agents/skills/full-stack-gen/SKILL.md)。

## 会做什么

### 工作模式（每次先确认）

| 模式 | 行为 |
| ---- | ---- |
| 新产品 | 问产品名与前端范围 → 建独立目录 → Docker 拉起 PostgreSQL + Redis → 按子规范生成代码与镜像文件 |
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

### 主题色

新建前端或用户说「改主题色 / 换品牌色」时，Codex 会贴**主题配色表单**供自填 HEX。  
已填用你的值；未填走自适应（主色推梯度，其余 Element Plus 默认）；整表跳过则整表 EP 默认。

## 文档地图

| 文档 | 用途 |
| ---- | ---- |
| [`产品经理-能力与提示词.md`](./产品经理-能力与提示词.md) | **产品经理**：能力边界 + 可复制提示词 |
| [`AGENTS.md`](./AGENTS.md) | Codex 仓库入口 |
| [`.agents/skills/full-stack-gen/SKILL.md`](./.agents/skills/full-stack-gen/SKILL.md) | 编排铁律与工作流 |
| [`01-stack-matrix.md`](./.agents/skills/full-stack-gen/01-stack-matrix.md) | 选型矩阵 |
| [`02-local-infra.md`](./.agents/skills/full-stack-gen/02-local-infra.md) | Docker Desktop / PG / Redis |
| [`03-existing-project.md`](./.agents/skills/full-stack-gen/03-existing-project.md) | 维护已有产品 |
| [`04-app-images.md`](./.agents/skills/full-stack-gen/04-app-images.md) | 各端 Dockerfile 约定 |
| [`05-push-remote.md`](./.agents/skills/full-stack-gen/05-push-remote.md) | 完成后询问推送远程 |
| [`vue3-frontend`](./.agents/skills/vue3-frontend/README.md) | Web 前端 |
| [`vue3-sys-frontend`](./.agents/skills/vue3-sys-frontend/README.md) | 管理后台 |
| [`nestjs-backend`](./.agents/skills/nestjs-backend/README.md) | NestJS 后端 |

## 本地基建（新产品）

- 需要本机 **Docker Desktop**（或等价 Docker 引擎）。  
- 产品根 `docker-compose.dev.yml` 拉起 PostgreSQL + Redis。  
- 后端开发 env 指向 `127.0.0.1` 上的库与 Redis；应用镜像的密钥在运行时注入，不写进 Dockerfile。

## 注意

- 这是 Codex skill，不是编辑器扩展市场插件。  
- 触发依赖 skill 位于 `.agents/skills` 或 `~/.agents/skills`，以及说法是否命中描述。  
- 已有产品迭代时，以旧代码为准，不要为对齐本文档而大改无关结构。
