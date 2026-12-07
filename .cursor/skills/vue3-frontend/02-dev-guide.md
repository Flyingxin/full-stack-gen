# 02 开发与部署规范（必备）

> 对齐后端 skill「03 开发与部署」思路：统一本地启动、环境、构建与 Docker。  
> **环境变量与依赖只添加当前已批准能力所需项**（见 [00](./00-required-vs-optional.md)）。

## 目标

统一 `dev` / 测试构建 / 生产构建；保证**局域网可访问**；测试与生产 Docker 分离。

## 工具链基线

| 项         | 属性 | 建议                                                     |
| ---------- | ---- | -------------------------------------------------------- |
| 包管理     | 必备 | **pnpm**（锁文件入库）                                   |
| 运行时     | 必备 | Node **24**（与 Dockerfile `node:24-alpine` 对齐）       |
| 框架       | 必备 | Vue 3 + Vite + TypeScript                                |
| UI         | 必备 | Element Plus（按需）                                     |
| CSS        | 必备 | CSS 变量主题 + Tailwind（见 [06](./06-theme-tokens.md)） |
| 质量       | 必备 | ESLint + Prettier + Stylelint + Husky + Commitlint       |
| E2E / 单测 | 可选 | Playwright / Vitest（未提可不扩）                        |

## 环境文件（根目录 `env/`）

Vite：`envDir: './env'`。客户端只暴露 `VITE_*`。

```text
<repo-root>/env/
├── .env.development    # 本地开发
├── .env.test           # 测试构建
└── .env.production     # 生产构建
```

| 文件               | Vite mode     | 脚本              |
| ------------------ | ------------- | ----------------- |
| `.env.development` | `development` | `pnpm dev`        |
| `.env.test`        | `test`        | `pnpm build:test` |
| `.env.production`  | `production`  | `pnpm build`      |

### KEY 分类（值不进文档）

| 类别       | 属性 | 示例 KEY                                       |
| ---------- | ---- | ---------------------------------------------- |
| API        | 必备 | `VITE_BASE_API`                                |
| 站点       | 必备 | `VITE_WEB_URL`                                 |
| WS         | 条件 | `VITE_WS_API`（有扫码/实时才配）               |
| Worker     | 条件 | `VITE_WORKER_BASE_API`（有 Worker 直连才配）   |
| CDN / 图床 | 按需 | `VITE_BASE_IMAGE_PATH` `VITE_MANIFEST_PATH`    |
| 外链产品   | 按需 | `VITE_OFFICIAL_URL` `VITE_OPENREPORT_ORIGIN` … |

约定：

1. **三环境键名对齐**，只允许值不同。
2. 本地可用 `VITE_BASE_API=/api` + Vite `server.proxy`。
3. **禁止**把密钥写入规范正文 / README / 提交说明。
4. 可提供 `.env.*.example` 供拷贝。

## 标准脚本

| 脚本                                         | 行为                                  |
| -------------------------------------------- | ------------------------------------- |
| `dev`                                        | 开发服；**必须**带局域网 host（见下） |
| `build`                                      | 生产构建（`.env.production`）         |
| `build:test`                                 | 测试构建（`--mode test`）             |
| `preview`                                    | 本地预览产物                          |
| `lint` / `lint:ts` / `lint:style` / `format` | 质量门                                |

## 局域网启动（必备本地项）

本地开发必须支持同一局域网内其它设备访问（真机、同事电脑），**不得默认只绑 127.0.0.1**。

### 推荐配置

```json
{
  "scripts": {
    "dev": "vite --host 0.0.0.0"
  }
}
```

或 `vite.config`：

```ts
server: {
  host: true, // 或 '0.0.0.0'
  port: 5277, // 端口全员统一，写入 README
  proxy: {
    '/api': {
      target: '<后端开发地址>',
      changeOrigin: true,
      rewrite: (p) => p.replace(/^\/api/, '')
    }
  }
}
```

| 项           | 约定                                                                             |
| ------------ | -------------------------------------------------------------------------------- |
| host         | `0.0.0.0` / `true`                                                               |
| port         | 固定；防火墙放行                                                                 |
| 本机访问     | `http://127.0.0.1:<port>`                                                        |
| 局域网       | `http://<本机局域网IP>:<port>`                                                   |
| 真机联调 API | 走开发机 proxy；后端 CORS / Origin 需放行；勿把 `localhost` API 写进手机可达配置 |

与后端联调：后端同样 `HOST=0.0.0.0`（见 nestjs-backend 03）；前端代理 target 指向后端局域网地址或本机端口。

## Docker（测试 / 生产，必备落盘）

生成前端工程时**必须写出这些文件**，不能只在检查清单打勾。模板与复制规则见编排 [04-app-images.md](../full-stack-gen/04-app-images.md)。

| 文件                           | 用途     | 镜像内构建                  |
| ------------------------------ | -------- | --------------------------- |
| `Dockerfile`                   | **生产** | `build` → `.env.production` |
| `Dockerfile_test`              | **测试** | `build:test` → `.env.test`  |
| `nginx/default.conf.template`  | 静态站 + `/api/` 反代 | `API_UPSTREAM`，默认同源转到后端 |
| `.dockerignore`                | 排除 `node_modules`、`dist`、`.git` | 不要排除构建需要的 `.env.production` / `.env.test` |

```bash
docker build -f Dockerfile_test -t <app>:test .
docker build -f Dockerfile -t <app>:prod .
```

要求：

- 测产 Dockerfile **分开**，禁止靠手工改命令区分环境
- `package.json` 含 `build` 与 `build:test`（`vite build --mode test`）
- 多阶段：`node` 构建 `dist/` → `nginx` 托管；时区 `Asia/Shanghai`
- 接口基址来自构建期 `VITE_*`；`/api` 由 nginx 反代，运行时可用 `-e API_UPSTREAM=` 改后端地址

## 本地最小启动

```bash
pnpm install
# 确认 env/.env.development
pnpm dev
# 终端 Network 地址可供局域网访问
```

## 检查清单

- [ ] `env/` 三文件键齐全
- [ ] `dev` 已 `--host 0.0.0.0`（或等价）
- [ ] `Dockerfile` + `Dockerfile_test`
- [ ] `tailwind.config.js` 在根目录；颜色走 CSS 变量（06）
- [ ] 与后端联调时双方均局域网可达

## 注意点

- `NODE_ENV` / Vite `mode` 拼写错误会导致吃错 env。
- 锁文件冲突用包管理器解决，禁止手改 lock 核心。
- Windows 防火墙可能拦截 Node 端口，需放行。
