# 10a 上传 / OSS 前端实现契约（可选）

> 用户点名上传时落地。原则见 [10](./10-upload-oss.md)。**未点名不生成。**

## 1. API

```ts
// src/api/oss.ts
import request from '@/utils/request'

export type OssSignature = {
  policy: string
  signature: string
  accessKeyId: string
  endpoint: string
  startsWith: string
  saveName: string
}

export const fetchSignature = (data: { fileName: string }, config?: object) => {
  return request.post<OssSignature>('/oss/signature', data, config)
}
```

## 2. 铁律

1. 签名失败（业务码非 200）→ Toast，不直传。
2. FormData 字段名与后端/OSS 约定一致：`policy` `signature` `OSSAccessKeyId` `key` `file` 等。
3. `key` / `saveName` = `startsWith + saveName`（或以后端返回为准）。
4. 限制：`accept`、最大 MB；超限前端直接 reject。
5. 组件卸载时取消进行中的 axios 上传（AbortController）。

## 3. Hook 模板

```ts
// src/hooks/useOssUpload.ts
import axios from 'axios'
import { fetchSignature } from '@/api/oss'

const MAX_MB = 10
const ALLOW = ['image/jpeg', 'image/png', 'image/webp', 'image/gif']

export function useOssUpload(options?: { maxMb?: number; allow?: string[] }) {
  const maxMb = options?.maxMb ?? MAX_MB
  const allow = options?.allow ?? ALLOW

  const uploadFile = async (file: File | Blob, fileName: string): Promise<string> => {
    if (file instanceof File) {
      if (!allow.includes(file.type)) throw new Error('不支持的文件类型')
      if (file.size > maxMb * 1024 * 1024) throw new Error(`文件不能超过 ${maxMb}MB`)
    }

    const res = await fetchSignature({ fileName })
    const sig = (res as any).data as {
      policy: string
      signature: string
      accessKeyId: string
      endpoint: string
      startsWith: string
      saveName: string
    }

    const key = `${sig.startsWith}${sig.saveName}`
    const form = new FormData()
    form.append('policy', sig.policy)
    form.append('signature', sig.signature)
    form.append('OSSAccessKeyId', sig.accessKeyId)
    form.append('key', key)
    form.append('success_action_status', '200')
    form.append('file', file)

    const ossRes = await axios.post(sig.endpoint, form, {
      headers: { 'Content-Type': 'multipart/form-data' }
    })
    if (ossRes.status !== 200 && ossRes.status !== 204) {
      throw new Error('上传失败')
    }
    return `${import.meta.env.VITE_BASE_IMAGE_PATH}${key}`
  }

  return { uploadFile }
}
```

## 4. UI 要点

- `el-upload` 用 `:http-request` 自定义，内部调 `uploadFile`。
- 展示进度可用 axios `onUploadProgress`。
- 成功把 URL 交给表单/编辑器，勿存本地 blob 当永久地址。

## 5. 成熟度自检

- [ ] 密钥未进前端
- [ ] 签名走 request；直传走独立 axios
- [ ] 类型/大小校验
- [ ] 200/204 判成功；URL 前缀正确
- [ ] 未点名需求时未生成本模块
