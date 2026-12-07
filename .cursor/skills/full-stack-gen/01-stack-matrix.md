# 01 选型矩阵

> 仅用于**新产品**脚手架。维护已有产品见 [03-existing-project.md](./03-existing-project.md)，以旧仓库为准，不必套本矩阵强行补端。

## 落盘结构（硬约定）

```text
<workspace>/<产品名或 full-stack-gen-XXX>/
├── docker-compose.dev.yml          # 仅 Postgres + Redis
├── frontend/                       # 仅 A / C；内含 Dockerfile + Dockerfile_test
├── frontend-admin/                 # 仅 B / C；内含 Dockerfile + Dockerfile_test
└── backend/                        # 始终；内含 Dockerfile + Dockerfile_test
```

各端镜像文件见 [04-app-images.md](./04-app-images.md)。产品根 compose 不替代它们。

- 产品根：用户产品名；未提供则 `full-stack-gen-001` 起递增。  
- 三端各自独立文件夹、独立工程；未选不建。  
- Nest 的 `apps/web` / `apps/sys` 只存在于 `backend/` 内部。

## 合法组合（仅此三种）

| 代号 | 用户说法 | 产品根下目录 | 不创建 |
| ---- | -------- | ------------ | ---- |
| A | Web + 后端 | `frontend` + `backend` | `frontend-admin` |
| B | 后台 + 后端 | `frontend-admin` + `backend` | `frontend` |
| C | 三个全要 | `frontend` + `frontend-admin` + `backend` | — |

非法：仅前端、仅两前端无后端、擅自加未选目录、把前端塞进 `backend/`。

## Agent 阅读清单

### A — Web + 后端

1. 在 `backend/`：`nestjs-backend` → `00` → 必备章 → 按需 \*a  
2. 在 `frontend/`：`vue3-frontend` → `00` → 必备章 → 按需 \*a  
3. Nest API 表面：`backend` 内 `apps/web`（+ 可选 all-in-one）

### B — 后台 + 后端

1. 在 `backend/`：`nestjs-backend` → `00` → 必备章 → 按需 \*a  
2. 在 `frontend-admin/`：`vue3-sys-frontend` → CORE → `04` 方案问卷 → 扩展按点名  
3. Nest API 表面：`backend` 内 `apps/sys`

### C — 全要

1. `backend/`（web + sys 表面）  
2. `frontend/`  
3. `frontend-admin/`  
4. 联调：两套前端的 API 基址、`client-type` 与 JWT 体系分开

## 后端表面映射

| 组合 | Prisma / 主库 | Redis 容器 | Nest apps（均在 backend/） |
| ---- | ------------- | ---------- | -------------------------- |
| A | 必备 | 必备（基建） | `web` |
| B | 必备 | 必备（基建） | `sys` |
| C | 必备 | 必备（基建） | `web` + `sys` |

> **基建 Redis**（容器 + `REDIS_*`）与「业务是否启用缓存/队列/单点」不同：  
> 容器始终拉起；业务 Redis 用法仍按 nestjs `00` 未提及不做。

## 生成顺序建议

1. 确定产品根名 → 创建产品根与按选型子目录  
2. 产品根 `docker-compose.dev.yml` + 验证容器  
3. `backend/` 骨架 + `.development.env`  
4. Prisma migrate / generate  
5. 已选的 `frontend/` 和/或 `frontend-admin/` 骨架 + API 基址  
6. 每个已创建端写入 `Dockerfile` + `Dockerfile_test`（04）  
7. 各端业务按用户点名能力继续  
