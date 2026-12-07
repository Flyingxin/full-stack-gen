# 06 — 全局主题配色范式

> 架构阶段就必须定主题。颜色只在**一处**声明（CSS 变量），再灌入 Tailwind 与 Element Plus。  
> **日常写样式默认用 Tailwind**；**主题色的唯一真相是 `--color-*`，不是 `tailwind.config` 里的 HEX。**  
> 用户未提供品牌色时，**整表填入 Element Plus 默认主题色**，保证开箱可用。

## 1. 主题配色表单（用户自填）

**何时贴表单**

| 场景 | 行为 |
| ---- | ---- |
| 新建 / 重构前端（架构阶段） | 定目录与技术栈之后、写第一屏业务之前，**贴出下方表单** |
| 用户提到改主题色 / 换品牌色 / 改主色 / 换肤色 | **立刻贴同一张表单**，等用户填完或明确说「其余默认」再改 token |
| 用户只给了一个 HEX、未说「改主题」 | 可按该项写入，其余仍走自适应；不必强行再贴整表 |

贴表单后**先等用户回复**，不要在未确认时凭空改色。

**表单原文（原样贴给用户）**

```text
【主题配色表单】请按需填写 HEX（如 #1677ff）。留空 = 该项走自适应（见下）。
可只填主品牌色；也可整表跳过（回复「跳过」或全留空）→ 整表用 Element Plus 默认。

── 主色 ──
primary（主品牌色）:
primary-hover（悬停）:
primary-active（按下）:
primary-disabled（禁用）:

── 语义色 ──
success（成功）:
warning（警告）:
danger（危险/错误）:
info（信息）:

── 文字色（可选）──
text-primary（标题）:
text-regular（正文）:
text-secondary（次要）:
text-placeholder（占位）:
text-disabled（禁用文字）:
text-inverse（反色字，默认常为 #ffffff）:

── 链接（可选）──
link:
```

**未填项自适应（与旧逻辑一致，禁止留空 CSS 变量）**

| 用户填写情况 | Agent 做法 |
| ------------ | ---------- |
| 整表跳过 / 全空 | 完整 token 写入 **Element Plus 默认主题**（见 §4） |
| 只填了 `primary` | 用该主色；`hover` / `active` / `disabled`、light/dark 梯度按主色推导；语义色 / 文字色用 EP 默认 |
| 填了部分字段 | **已填用用户值**；未填：主色相关由已有主色推导，其余用 EP 默认或 `link = primary` |
| 填了语义色但未填主色 | 主色及梯度仍用 EP 默认；语义色用用户值 |

推导完成后同步 Tailwind（`var(--color-*)`）与 Element Plus `--el-*`。

## 2. 推荐策略：TW 主力 + CSS 变量为源

### 2.1 怎么分工

| 层级                     | 做什么                                                  | 不做什么                                           |
| ------------------------ | ------------------------------------------------------- | -------------------------------------------------- |
| **CSS 变量 `--color-*`** | 唯一色源；问卷/换肤只改这里                             | 不要在业务里再维护第二套 HEX                       |
| **Tailwind**             | **默认写 UI 的主力**（`bg-primary`、`text-secondary`…） | 不要在 `tailwind.config` 写死与 token 不一致的 HEX |
| **Element Plus**         | 通过 `--el-*` ← `--color-*` 吃同一套色                  | 不要靠页面里覆盖 EP 选择器改色                     |
| **少量 SCSS**            | 复杂选择器、第三方穿透、非颜色 mixin                    | 新颜色类优先 TW，避免 SCSS 再抄一份色值            |

```text
:root { --color-primary: … }     ← 唯一色源
        │
        ├─→ Tailwind theme.extend.colors  →  var(--color-*)
        ├─→ Element Plus --el-*           →  var(--color-*)
        └─→ 少量 SCSS / JS 读色           →  var(--color-*) / getComputedStyle
```

### 2.2 为什么不能「只配在 Tailwind」

| 缺口              | 说明                                                                             |
| ----------------- | -------------------------------------------------------------------------------- |
| EP 不读 TW config | `el-button` 等只认 `--el-color-*`，改 `theme.colors` 不会自动变组件库            |
| 非 TW 区域        | `scoped` SCSS、图表、导出等需要 `var()` 或读计算样式                             |
| 作用域限制        | 若存在 `important: '.tw-scope'`，未包 scope 时 TW 色类不生效，不能当全局唯一入口 |
| 运行时换肤        | 改 CSS 变量即可；纯构建期 HEX 更难动态切                                         |

结论：**默认用 Tailwind 写类名 ✅；主题配置入口仍是 CSS 变量 ✅；仅改 tailwind.config 的 HEX ❌。**

### 2.3 Tailwind 对接示例

`tailwind.config` 中颜色一律引用变量（勿再写死品牌 HEX）：

```js
// tailwind.config.js（示意）
export default {
  content: ['./src/**/*.{vue,js,ts,jsx,tsx,html}'],
  // 若项目启用了 important scope，使用处外层需包对应 class（本仓为 .tw-scope）
  theme: {
    extend: {
      colors: {
        primary: {
          DEFAULT: 'var(--color-primary)',
          hover: 'var(--color-primary-hover)',
          active: 'var(--color-primary-active)',
          disabled: 'var(--color-primary-disabled)',
          // 需要梯度工具类时再展开：
          soft: 'var(--color-primary-light-9)',
          border: 'var(--color-primary-light-5)'
        },
        success: 'var(--color-success)',
        warning: 'var(--color-warning)',
        danger: 'var(--color-danger)',
        error: 'var(--color-error)',
        info: 'var(--color-info)',
        link: 'var(--color-link)',
        // 文字：避免与 Tailwind 内置 text-* 语义混淆时，可用中性色命名
        ink: {
          primary: 'var(--color-text-primary)',
          regular: 'var(--color-text-regular)',
          secondary: 'var(--color-text-secondary)',
          placeholder: 'var(--color-text-placeholder)',
          disabled: 'var(--color-text-disabled)',
          inverse: 'var(--color-text-inverse)'
        }
      }
    }
  }
}
```

业务优先写法：

```html
<div class="tw-scope">
  <button class="bg-primary hover:bg-primary-hover text-ink-inverse">提交</button>
  <p class="text-ink-secondary">说明文案</p>
  <a class="text-link">链接</a>
</div>
```

无合适工具类、或非 TW 区域时，再退回：

```scss
color: var(--color-text-secondary);
background: var(--color-primary-light-9);
```

### 2.4 单一数据源与落点

**禁止**在业务组件里写死 `#409EFF`、`#7e43ff` 等魔法色（除非是插画/第三方资源本身要求）。

推荐落点：

| 文件                                             | 职责                                     |
| ------------------------------------------------ | ---------------------------------------- |
| `src/assets/style/theme.css`（或 `tokens.scss`） | 声明全部 `--color-*`                     |
| 同文件或 `element-theme.scss`                    | 把 `--color-*` 映射到 `--el-*`           |
| `tailwind.config.*`                              | `theme.extend.colors` → `var(--color-*)` |
| `main.ts`                                        | 确保 theme 全局样式最先引入              |

改主题 = 只改 token 文件（或架构问卷结果重新生成该文件）；**不必改**业务类名，也**不应**只改 Tailwind HEX。

## 3. Token 清单（必要全局配色）

### 3.1 主色与交互态

| Token                      | 用途                          | 未指定时                       |
| -------------------------- | ----------------------------- | ------------------------------ |
| `--color-primary`          | 主品牌色：按钮、链接、选中态  | Element Plus 默认主色          |
| `--color-primary-hover`    | 悬停（通常加深/变亮约 8–10%） | 由主色推导，或 EP hover 对应值 |
| `--color-primary-active`   | 按下（再深一档）              | 由主色推导                     |
| `--color-primary-disabled` | 禁用（降饱和 / 提高透明度）   | 由主色推导                     |

### 3.2 主色浅色 / 深色梯度

| Token                                                 | 用途                         | 未指定时                            |
| ----------------------------------------------------- | ---------------------------- | ----------------------------------- |
| `--color-primary-light-1` ~ `--color-primary-light-9` | 背景、弱边框、标签、浅底选中 | 按 EP 算法：主色与白混合的 9 级浅色 |
| `--color-primary-dark-1` ~ `--color-primary-dark-9`   | 强调描边、深底、强选中       | 按 EP 算法：主色与黑混合的 9 级深色 |

约定：数字越大通常越浅（light）或越深（dark），与 Element Plus `light-N` / `dark-N` 语义对齐，便于映射 `--el-color-primary-light-N`。

### 3.3 语义色

| Token                              | 用途                                 | 未指定时   |
| ---------------------------------- | ------------------------------------ | ---------- |
| `--color-success`                  | 成功（绿）                           | EP Success |
| `--color-warning`                  | 警告（橙/黄）                        | EP Warning |
| `--color-danger` / `--color-error` | 错误（红）；二者保持同值或明确 alias | EP Danger  |
| `--color-info`                     | 信息（蓝/灰）                        | EP Info    |

语义色也可按需生成 `*-hover` / `*-light-N`；最小集先保证实色 token 存在。

### 3.4 文字色

| Token                      | 用途                          | 未指定时              |
| -------------------------- | ----------------------------- | --------------------- |
| `--color-text-primary`     | 主要文字（标题）              | EP text primary       |
| `--color-text-regular`     | 正文                          | EP text regular       |
| `--color-text-secondary`   | 次要文字                      | EP text secondary     |
| `--color-text-placeholder` | 占位符                        | EP text placeholder   |
| `--color-text-disabled`    | 禁用文字                      | EP text disabled      |
| `--color-text-inverse`     | 反色文字（深色/主色实心底上） | `#ffffff`（常见默认） |

### 3.5 链接

| Token          | 用途       | 未指定时                                |
| -------------- | ---------- | --------------------------------------- |
| `--color-link` | 链接默认色 | 通常等于 `--color-primary` 或 EP 链接色 |

可扩展（非最小集，需要时再加）：`--color-link-hover`、`--color-link-active`、`--color-link-visited`。

## 4. 跳过填写时的默认策略

用户跳过主题问卷 → **生成完整 token 表，值取 Element Plus 默认主题**（不要留空变量）。

参考默认值（与 Element Plus 常见默认一致，升级 EP 大版本时核对一次）：

```css
:root {
  /* Primary */
  --color-primary: #409eff;
  --color-primary-hover: #79bbff; /* 实践中也可按「加深 8–10%」生成；以下与 EP 映射为准 */
  --color-primary-active: #337ecc;
  --color-primary-disabled: #a0cfff;

  /* 浅色梯度 light-1 … light-9（示例：与 EP mix 白一致时由工具生成） */
  --color-primary-light-1: #53a8ff;
  --color-primary-light-2: #66b1ff;
  --color-primary-light-3: #79bbff;
  --color-primary-light-4: #8cc5ff;
  --color-primary-light-5: #a0cfff;
  --color-primary-light-6: #b3d8ff;
  --color-primary-light-7: #c6e2ff;
  --color-primary-light-8: #d9ecff;
  --color-primary-light-9: #ecf5ff;

  /* 深色梯度 dark-1 … dark-9（最小可先提供 dark-2 等 EP 常用档，其余按算法补齐） */
  --color-primary-dark-2: #337ecc;

  /* Semantic */
  --color-success: #67c23a;
  --color-warning: #e6a23c;
  --color-danger: #f56c6c;
  --color-error: var(--color-danger);
  --color-info: #909399;

  /* Text */
  --color-text-primary: #303133;
  --color-text-regular: #606266;
  --color-text-secondary: #909399;
  --color-text-placeholder: #a8abb2;
  --color-text-disabled: #c0c4cc;
  --color-text-inverse: #ffffff;

  /* Link */
  --color-link: var(--color-primary);
}
```

说明：

- `hover` / `active` / `disabled` 若与上表观感不一致，**以「映射后的 Element Plus 实际表现」为准**，可用官方主题生成器或 `@element-plus/theme-chalk` 的 mix 规则生成后回填。
- `dark-1~9` 未全部使用时，至少保证业务与 EP 用到的档位有值（常见 `dark-2`）。
- `--color-error` 建议 `var(--color-danger)`，避免两套红。

## 5. 映射到 Element Plus

业务用 `--color-*`；组件库用 `--el-*`。在全局样式中桥接一次：

```css
:root {
  /* …先声明 --color-* … */

  --el-color-primary: var(--color-primary);
  --el-color-primary-light-1: var(--color-primary-light-1);
  --el-color-primary-light-2: var(--color-primary-light-2);
  --el-color-primary-light-3: var(--color-primary-light-3);
  --el-color-primary-light-4: var(--color-primary-light-4);
  --el-color-primary-light-5: var(--color-primary-light-5);
  --el-color-primary-light-6: var(--color-primary-light-6);
  --el-color-primary-light-7: var(--color-primary-light-7);
  --el-color-primary-light-8: var(--color-primary-light-8);
  --el-color-primary-light-9: var(--color-primary-light-9);
  --el-color-primary-dark-2: var(--color-primary-dark-2);
  /* 其余 dark-N 按需映射 */

  --el-color-success: var(--color-success);
  --el-color-warning: var(--color-warning);
  --el-color-danger: var(--color-danger);
  --el-color-error: var(--color-error);
  --el-color-info: var(--color-info);

  --el-text-color-primary: var(--color-text-primary);
  --el-text-color-regular: var(--color-text-regular);
  --el-text-color-secondary: var(--color-text-secondary);
  --el-text-color-placeholder: var(--color-text-placeholder);
  --el-text-color-disabled: var(--color-text-disabled);
}
```

这样改 `--color-primary` 即可同时驱动按钮（EP）与业务自定义样式。

## 6. 业务代码怎么用

**优先 Tailwind（主力）：**

```html
<div class="tw-scope">
  <button
    class="bg-primary hover:bg-primary-hover active:bg-primary-active disabled:bg-primary-disabled text-ink-inverse"
  >
    提交
  </button>
  <span class="bg-primary-soft text-primary border border-primary-border">标签</span>
  <p class="text-ink-secondary">次要说明</p>
</div>
```

**次选：直接 CSS 变量（SCSS / 非 TW 区域）：**

```scss
.cta {
  color: var(--color-text-inverse);
  background: var(--color-primary);
  &:hover {
    background: var(--color-primary-hover);
  }
}

.tag-soft {
  color: var(--color-primary);
  background: var(--color-primary-light-9);
  border-color: var(--color-primary-light-5);
}
```

**Element Plus：** 使用官方组件即可，颜色已由 `--el-*` 映射，无需再包一层主题 class。

## 7. AI 执行清单

架构或换肤任务按序执行：

1. [ ] 询问用户是否提供 `--color-primary`（及其它覆盖项）
2. [ ] **有提供**：写入 `--color-*` token，并生成 hover/active/disabled + light-1~9 + 必要 dark
3. [ ] **跳过**：用第 4 节 Element Plus 默认值填满整表
4. [ ] 建立 `--color-*` → `--el-*` 映射
5. [ ] `tailwind.config` 的 colors **全部**改为 `var(--color-*)`，删除与之重复的硬编码 HEX
6. [ ] 全局 theme 样式在 `main` 最先引入
7. [ ] 新 UI **默认用 TW 类**；不能用 TW 时用 `var(--color-*)`；不新增散落 HEX
8. [ ] 若存在 `.tw-scope` 等 important 作用域，使用 TW 色类的节点外层包好

## 8. 与本仓库现状

本仓历史写法仍有 SCSS `$theme-color: #7e43ff` 与 Tailwind `primary` HEX（双源）。  
**范式目标：** CSS 变量为源 + Tailwind 主力消费 + EP 映射；存量可渐进迁移。对照见 [07-repo-examples.md](./07-repo-examples.md)。
