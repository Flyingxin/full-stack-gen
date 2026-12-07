# 03 编码规范（必备）

> 改代码时默认遵守。与邻域文件冲突时，**优先与同目录现有风格对齐**。  
> 联调成功码 / 请求头见 [05-api-integration.md](./05-api-integration.md)；开发环境见 [02-dev-guide.md](./02-dev-guide.md)。

## 1. 文件与命名

| 类型     | 约定                | 示例                         |
| -------- | ------------------- | ---------------------------- |
| 跨页组件 | PascalCase          | `UserCard.vue`               |
| 页面入口 | 可与现有仓一致      | `home.vue`、`index.vue`      |
| Hook     | `use` + Camel       | `useLogin.ts`                |
| API 模块 | 小写/短横线         | `user.ts`、`new-template.ts` |
| Store    | 导出 `useXxxStore`  | `login.ts`                   |
| 枚举     | `enums/<module>.ts` | `http.ts`                    |
| 常量     | `const/<module>.ts` | —                            |
| 类型     | `types/<module>`    | `api.d.ts`                   |

## 2. Import

1. 跨目录一律 `@/`。
2. 禁止深层 `../../../`（建议 ESLint 限制）。
3. 同目录 `./` 允许。
4. UI 库已 auto-import 则不必全量引入。
5. HTTP：`import request from '@/utils/request'`。

## 3. Vue 组件

```vue
<template><!-- 保持可读 --></template>

<script setup lang="ts">
// 类型/枚举 → vue/router → hooks/store/api → props/emits → 逻辑
</script>

<style scoped lang="scss">
/* :deep() 穿透 */
</style>
```

- 不在组件里 `new axios`；走 `api/`。
- 全局弹层用 Store。

## 4. 样式与主题色

| 规则         | 说明                                                                    |
| ------------ | ----------------------------------------------------------------------- |
| 全局配色     | `var(--color-*)`；见 [06-theme-tokens.md](./06-theme-tokens.md)         |
| Element Plus | `--el-*` ← `--color-*`                                                  |
| Tailwind     | 根目录 `tailwind.config.js`；colors → CSS 变量；有 scope 须包约定 class |
| 禁止         | 组件内散落品牌 HEX（插画除外）                                          |

## 5. 状态与副作用

| 场景       | 做法                          |
| ---------- | ----------------------------- |
| 登录态     | 单一 Store + 约定 token 键    |
| 长流程草稿 | 独立 Store + 明确持久化介质   |
| 退出       | 统一 action；可保留 `fixed_*` |
| 跨组件事件 | mitt **或** Store，勿双轨扩散 |

## 6. 错误与反馈

- Toast 默认在请求拦截器（见 05）。
- `hideError` 静默；特殊业务码集中处理。
- 页面只处理成功后 UI 或少数二次引导。

## 7. 格式化与 Lint

| 工具       | 建议                              |
| ---------- | --------------------------------- |
| Prettier   | 全仓统一 printWidth / 引号 / 分号 |
| ESLint     | vue3 + TS                         |
| Stylelint  | CSS/SCSS/Vue                      |
| Commitlint | Conventional Commits              |

本仓：`printWidth: 120`、单引号、无分号、无 trailing comma。

## 8. 新增功能检查清单

1. [ ] 已走 [00](./00-required-vs-optional.md) 裁剪（未提的可选不做）
2. [ ] 主题已定或回落 EP 默认（06）
3. [ ] 路由 / views / api / types / enums|const 按模块补齐
4. [ ] 跨页才加 Store；流式仅在已批准时加
5. [ ] 联调遵守 05（成功码 200、鉴权头）
6. [ ] Lint 通过；无密钥入库

## 9. 禁止项

- Vuex + Pinia 混用
- 成功码 0/200 混用
- 业务里手写 Authorization
- 无关大重构
- 提交真实密钥

## 10. 提交信息

```text
feat: …
fix: …
refactor: …
docs: …
```
