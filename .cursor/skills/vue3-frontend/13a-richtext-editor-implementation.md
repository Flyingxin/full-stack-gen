# 13a 富文本 / TipTap 实现契约（可选）

> 用户点名编辑器时落地。原则见 [13](./13-richtext-editor.md)。**未点名不生成。**

## 1. 依赖（触发后才引入）

按需：`@tiptap/vue-3`、`@tiptap/starter-kit`、以及确认过的扩展（Underline、Color、Table、`tiptap-markdown` 等）。  
**未做编辑器的项目不要预装。**

## 2. Hook 工厂

```ts
// src/hooks/useMarkdownEditor.ts
import { onBeforeUnmount } from 'vue'
import { Editor, type EditorOptions } from '@tiptap/vue-3'
import StarterKit from '@tiptap/starter-kit'
import Underline from '@tiptap/extension-underline'
import { Color } from '@tiptap/extension-color'
import TextStyle from '@tiptap/extension-text-style'
import Highlight from '@tiptap/extension-highlight'
import { Markdown } from 'tiptap-markdown'
// Table 等按产品确认再加

export function useMarkdownEditor(options?: Partial<EditorOptions>) {
  const editor = new Editor({
    extensions: [
      StarterKit,
      Underline,
      Color,
      TextStyle,
      Highlight.configure({ multicolor: true }),
      Markdown.configure({
        html: true,
        tightLists: true,
        bulletListMarker: '-',
        linkify: false,
        breaks: false,
        transformPastedText: true,
        transformCopiedText: true
      })
      // 业务扩展：仅在需求确认后追加
    ],
    editable: true,
    ...options
  })

  onBeforeUnmount(() => {
    editor.destroy()
  })

  return editor
}
```

若希望与「非 setup 顶层」兼容，可返回 Editor 并由调用方在 `onBeforeUnmount` 销毁——**二选一写进项目约定，全仓统一**。

## 3. 页面用法

```vue
<template>
  <editor-content :editor="editor" />
</template>

<script setup lang="ts">
import { EditorContent } from '@tiptap/vue-3'
import { useMarkdownEditor } from '@/hooks/useMarkdownEditor'

const editor = useMarkdownEditor({
  editable: true,
  content: props.initialMarkdown,
  onUpdate: ({ editor }) => {
    emit('update:modelValue', editor.storage.markdown?.getMarkdown?.() ?? editor.getHTML())
  }
})
</script>
```

## 4. 铁律

1. 扩展集不在页面临时 `push`。
2. 销毁必做，防内存泄漏。
3. Markdown 存盘格式与后端约定（md vs html）写死一种。
4. 自定义 Mark/Node 放 `components/Tiptap/extensions`，命名清晰。
5. 未提表格/Mermaid/引用 → 不要默认塞进扩展列表。

## 5. 成熟度自检

- [ ] 单一 hook 创建
- [ ] destroy 生命周期正确
- [ ] 扩展与需求子集一致
- [ ] 读写 API 明确（md/html）
- [ ] 未点名未生成编辑器模块
