# 07 本仓库落地举例（可选）

> 把通用范式映射到本仓真实路径；不是业务说明书。

## 1. 栈与入口

| 范式概念 | 本仓位置                                                                           |
| -------- | ---------------------------------------------------------------------------------- |
| 启动     | `src/main.ts`                                                                      |
| 根组件   | `src/App.vue`                                                                      |
| 布局壳   | 现状 `src/views/layout/`；**范式** `src/layout/` 并列 + 平铺 Header/Footer/Sidebar |
| 请求封装 | `src/utils/request.ts`                                                             |
| SSE      | `src/utils/sse.ts`                                                                 |
| 环境     | `env/.env.development\|test\|production`，`envDir: ./env`                          |
| Docker   | `Dockerfile` / `Dockerfile_test`                                                   |
| Tailwind | 根目录 `tailwind.config.js`（`important: '.tw-scope'`）                            |
| 别名     | `@` → `src`                                                                        |

## 2. 分层对照

| 范式      | 本仓                                            |
| --------- | ----------------------------------------------- |
| API       | `src/api/*.ts`                                  |
| Store     | `src/store/`（非 `stores/`）                    |
| Hooks     | `src/hooks/use*.ts`                             |
| 路由      | `src/router/modules/*.ts`                       |
| 类型/枚举 | `src/types/`、`src/enums/`                      |
| 常量      | 现状 `enums/constant.ts`；范式建议 `src/const/` |

## 3. 取舍

| 选项   | 本仓                                                                                |
| ------ | ----------------------------------------------------------------------------------- |
| 登录   | 弹层；HTTP 401 → `setIsShowScan(true)`（对接 Nest 时建议补 body.code===401，见 05） |
| 成功码 | **200**                                                                             |
| 凭证   | `localStorage.token` + Bearer + `client-type: pc`                                   |
| 局域网 | `pnpm dev` → `vite --host 0.0.0.0`；端口 5277                                       |
| 主题   | 历史 `$theme-color` / TW HEX；目标见 06                                             |

## 4. 命令

```bash
pnpm dev
pnpm build
pnpm build:test
pnpm lint
pnpm lint:ts
pnpm format
```

## 5. 后端

字段与表结构以后端仓库为准；联调语义对齐 [05-api-integration.md](./05-api-integration.md) 与 nestjs-backend「04 接口约定」。
