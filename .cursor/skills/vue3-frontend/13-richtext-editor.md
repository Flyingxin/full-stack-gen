# 13 富文本 / Markdown 编辑器（可选 · 原则）

> **未提及** TipTap、Markdown 编辑、正文编辑器 → **整章不落地、不写相关代码**。  
> 成熟实现：[13a-richtext-editor-implementation.md](./13a-richtext-editor-implementation.md)。

## 目标

用 **单一 hook 工厂**创建编辑器实例，统一扩展集、销毁与内容读写，避免页面复制 `new Editor`。

## 铁律

1. 扩展列表集中在 hook（或 `editor/extensions.ts`），业务页只传 `editable` / `content` / 回调。
2. 组件卸载必须 `editor.destroy()`。
3. 受控内容用约定 API（`setContent` / `getMarkdown`），禁止直接啃 ProseMirror 内部除非封装层。
4. 只读预览与可编辑共用扩展集时可分 `editable: false`。
5. 大文档注意防抖保存；未提「协同」不做 CRDT/WS 编辑同步。

## 落点

| 层   | 路径                                 |
| ---- | ------------------------------------ |
| Hook | `src/hooks/useMarkdownEditor.ts`     |
| 扩展 | `src/components/Tiptap/extensions/*` |
| 业务 | views 内 `EditorContent` + hook      |
