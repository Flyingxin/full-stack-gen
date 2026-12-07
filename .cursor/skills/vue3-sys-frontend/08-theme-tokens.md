# 全局主题配色规范

> 架构阶段就必须定主题。颜色只在**一处**声明（CSS 变量 `--color-*`），再灌入 Element Plus（及可选的 Tailwind）。  
> **主题色的唯一真相是 `--color-*`，不是业务里的魔法 HEX，也不是 `tailwind.config` 里写死的色值。**  
> 用户未提供品牌色时，**整表填入 Element Plus 默认主题色**，保证开箱可用。

本规范吸收自通用 Vue3 前端主题范式，并适配管理后台：**CSS 变量 + EP 映射属于 CORE**；**Tailwind 为扩展**，未点名不引入。

## 1. 主题配色表单（用户自填）

**何时贴表单**

| 场景 | 行为 |
| ---- | ---- |
| 新建 / 重构管理端（与 [方案问卷](./04-scheme-choices.md) 同期） | 架构阶段**贴出下方表单** |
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

推导完成后映射 Element Plus `--el-*`；若启用了 Tailwind 扩展，colors 一律 `var(--color-*)`。

## 2. 单一色源策略

```text
:root { --color-primary: … }     ← 唯一色源
        │
        ├─→ Element Plus --el-*           →  var(--color-*)   【CORE】
        ├─→ 业务 SCSS / 内联样式          →  var(--color-*)   【CORE】
        └─→ Tailwind theme.extend.colors  →  var(--color-*)   【仅 ext.style.tailwind】
```

| 层级 | 做什么 | 不做什么 |
|------|--------|----------|
| **CSS 变量 `--color-*`** | 唯一色源；问卷/换肤只改这里 | 不要在业务里再维护第二套 HEX |
| **Element Plus** | `--el-*` ← `--color-*` | 不要靠页面里覆盖 EP 选择器改色 |
| **SCSS** | 复杂选择器、第三方穿透；颜色用 `var(--color-*)` | 不要用 `$theme-color: #xxx` 当第二色源 |
| **Tailwind（扩展）** | 工具类写 UI；colors 全部 `var(--color-*)` | 不要在 config 写死与 token 不一致的 HEX |

**禁止**在业务组件里写死 `#409EFF`、`#7e43ff` 等魔法色（插画 / 第三方资源本身要求除外）。

### 推荐落点

| 文件 | 职责 | 级别 |
|------|------|------|
| `src/assets/styles/theme.css`（或 `tokens.scss`） | 声明全部 `--color-*` | CORE |
| 同文件或 `element-theme.scss` | `--color-*` → `--el-*` | CORE |
| `main.ts` | theme 全局样式**最先**引入 | CORE |
| `tailwind.config.*` | `theme.extend.colors` → `var(--color-*)` | 仅扩展 |

改主题 = 只改 token 文件；**不必改**业务类名，也**不应**只改 Tailwind / SCSS 里的散落 HEX。

## 3. Token 清单（必要全局配色）

### 3.1 主色与交互态

| Token | 用途 | 未指定时 |
|-------|------|----------|
| `--color-primary` | 主品牌色 | EP 默认主色 |
| `--color-primary-hover` | 悬停 | 由主色推导或 EP 对应值 |
| `--color-primary-active` | 按下 | 由主色推导 |
| `--color-primary-disabled` | 禁用 | 由主色推导 |

### 3.2 主色浅 / 深梯度

| Token | 用途 | 未指定时 |
|-------|------|----------|
| `--color-primary-light-1` ~ `light-9` | 浅底、弱边框、标签 | 主色与白混合 9 级（对齐 EP） |
| `--color-primary-dark-1` ~ `dark-9` | 强调描边、深底 | 主色与黑混合；至少保证业务与 EP 用到的档（常见 `dark-2`） |

数字越大通常越浅（light）或越深（dark），便于映射 `--el-color-primary-light-N`。

### 3.3 语义色

| Token | 用途 | 未指定时 |
|-------|------|----------|
| `--color-success` | 成功 | EP Success |
| `--color-warning` | 警告 | EP Warning |
| `--color-danger` / `--color-error` | 错误；建议 `error` alias 到 `danger` | EP Danger |
| `--color-info` | 信息 | EP Info |

### 3.4 文字色

| Token | 用途 | 未指定时 |
|-------|------|----------|
| `--color-text-primary` | 标题 | EP text primary |
| `--color-text-regular` | 正文 | EP text regular |
| `--color-text-secondary` | 次要 | EP text secondary |
| `--color-text-placeholder` | 占位 | EP text placeholder |
| `--color-text-disabled` | 禁用 | EP text disabled |
| `--color-text-inverse` | 深色/主色实心底上反色字 | `#ffffff` |

### 3.5 链接

| Token | 用途 | 未指定时 |
|-------|------|----------|
| `--color-link` | 链接默认色 | 通常 `var(--color-primary)` |

按需再加：`--color-link-hover` / `active` / `visited`（非最小集）。

## 4. 跳过填写时的默认策略

用户跳过主题问卷 → **生成完整 token 表，值取 Element Plus 默认主题**（不要留空变量）。

```css
:root {
  /* Primary */
  --color-primary: #409eff;
  --color-primary-hover: #79bbff;
  --color-primary-active: #337ecc;
  --color-primary-disabled: #a0cfff;

  --color-primary-light-1: #53a8ff;
  --color-primary-light-2: #66b1ff;
  --color-primary-light-3: #79bbff;
  --color-primary-light-4: #8cc5ff;
  --color-primary-light-5: #a0cfff;
  --color-primary-light-6: #b3d8ff;
  --color-primary-light-7: #c6e2ff;
  --color-primary-light-8: #d9ecff;
  --color-primary-light-9: #ecf5ff;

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

`hover` / `active` / 梯度若与观感不一致，**以映射后的 Element Plus 实际表现为准**，可用官方主题生成器或 mix 规则回填。

## 5. 映射到 Element Plus（CORE）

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

官方组件直接使用即可，无需再包一层主题 class。

## 6. 业务代码怎么用

**默认（无 Tailwind）：**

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

**启用 `ext.style.tailwind` 后：** config 颜色一律引用变量；业务优先工具类（如 `bg-primary`、`text-ink-secondary`）。若存在 `important: '.tw-scope'`，使用 TW 色类的节点外层须包好约定 class。

示意（仅扩展启用时）：

```js
// tailwind.config.* — colors 勿写死品牌 HEX
theme: {
  extend: {
    colors: {
      primary: {
        DEFAULT: 'var(--color-primary)',
        hover: 'var(--color-primary-hover)',
        active: 'var(--color-primary-active)',
        disabled: 'var(--color-primary-disabled)',
        soft: 'var(--color-primary-light-9)',
        border: 'var(--color-primary-light-5)'
      },
      success: 'var(--color-success)',
      warning: 'var(--color-warning)',
      danger: 'var(--color-danger)',
      error: 'var(--color-error)',
      info: 'var(--color-info)',
      link: 'var(--color-link)',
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
```

## 7. 与扩展模块的边界

| 能力 | 级别 | 说明 |
|------|------|------|
| Token 文件 + EP 映射 | **CORE** | 新项目默认交付；可跳过问卷但必须有 EP 默认整表 |
| Tailwind 对接 | `ext.style.tailwind` | 点名才引入依赖与 config |
| 运行时换肤面板 / 布局设置抽屉 | `ext.layout.settings` | 改的仍应是 `--color-*`（或写回 token 同源逻辑） |
| 暗色模式整套 | `ext.style.dark` | 未点名不做；若做则用同一套变量在 `[data-theme=dark]` 覆盖 |

主题与 [04 方案选择](./04-scheme-choices.md) 正交：无论是否登录/RBAC，CORE 都应具备 token 文件。

## 8. AI / 脚手架执行清单

1. [ ] 询问是否提供 `--color-primary`（及其它覆盖项）
2. [ ] **有提供**：写入完整 `--color-*`，生成 hover/active/disabled + light-1~9 + 必要 dark
3. [ ] **跳过**：用第 4 节 EP 默认值填满整表
4. [ ] 建立 `--color-*` → `--el-*` 映射
5. [ ] `main` 最先引入 theme 全局样式
6. [ ] 新 UI：用 `var(--color-*)`（或已启用 TW 时的工具类）；不新增散落 HEX
7. [ ] **未点名 Tailwind**：不安装、不生成 `tailwind.config`
8. [ ] 若启用 TW：config colors 全部 `var(--color-*)`，删除重复硬编码 HEX；注意 scope 包裹
