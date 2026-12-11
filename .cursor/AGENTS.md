# Agent 入口（full-stack-gen）

给人看的使用说明见仓库根 [`README.md`](../README.md)。  
生成新产品或维护已有「Web / 管理后台 / NestJS」工程时，**先读编排 skill**。

## 编排（必读）

[`.cursor/skills/full-stack-gen/SKILL.md`](./skills/full-stack-gen/SKILL.md)

流程摘要：

1. **工作模式**：新产品，还是维护/迭代已有产品  
2. **新产品**：产品名（或 `full-stack-gen-XXX`）→ 栈选型 → 工作区下建产品根，内含独立 `frontend` / `frontend-admin` / `backend`（按选型）→ Docker 拉起数据库 → 按子 skill 生成 → 各端写入 `Dockerfile` 与 `Dockerfile_test`  
3. **已有产品**：索取前后端项目路径 → 检测数据库与（必要时）Redis → **旧代码规范优先于本仓文档** → 按原项目风格迭代  
4. **收尾（两种模式都要）**：询问是否推送到指定仓库；由产品/UI 填仓库链接、`user.name`、`user.email`；无推送权限只提示。见 [`skills/full-stack-gen/05-push-remote.md`](./skills/full-stack-gen/05-push-remote.md)

已有产品细节：[`skills/full-stack-gen/03-existing-project.md`](./skills/full-stack-gen/03-existing-project.md)

## 子规范（主要服务新产品；已有产品仅参考）

| 端 | 目录 |
| -- | ---- |
| Web 前端 | [`skills/vue3-frontend`](./skills/vue3-frontend/README.md) |
| 管理后台前端 | [`skills/vue3-sys-frontend`](./skills/vue3-sys-frontend/README.md) |
| NestJS 后端 | [`skills/nestjs-backend`](./skills/nestjs-backend/README.md) |
