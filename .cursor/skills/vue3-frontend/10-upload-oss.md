# 10 上传 / OSS（可选 · 原则）

> **未提及**上传、直传、选图、附件 → **整章不落地、不写相关代码**。  
> 成熟实现：[10a-upload-oss-implementation.md](./10a-upload-oss-implementation.md)。  
> 后端对齐：nestjs-backend OSS 签名 / HEAD 校验（09a）。

## 目标

浏览器 **直传对象存储**：先向业务 API 取签名，再 PUT/POST 到 OSS；业务库只存 key/URL。

## 流程

```text
1) POST /api/oss/signature  → policy / signature / endpoint / key 前缀（走 request）
2) 浏览器直传 OSS endpoint（multipart 或 PUT）
3) 可选：业务保存前由后端 HEAD 校验对象存在
```

## 铁律

1. **AccessKeySecret 永不进前端**；只使用服务端下发的短时签名。
2. 类型与大小前端先拦一层；以后端 policy 为准。
3. 上传成功判定：OSS HTTP 200/204（不是业务 `code`）。
4. 返回给业务的 URL = 约定 CDN/公网前缀 + key（如 `VITE_BASE_IMAGE_PATH`）。
5. 直传请求**不要**走带 Bearer 的业务 Axios 默认实例去打 OSS（host 不同）；签名接口走 `request`。

## 落点

| 层   | 路径                                           |
| ---- | ---------------------------------------------- |
| API  | `src/api/oss.ts`                               |
| Hook | `src/hooks/useUpload.ts` / `useUploadImage.ts` |
| UI   | `src/components/Upload/*`（按需）              |

## 环境

| KEY                    | 说明                |
| ---------------------- | ------------------- |
| `VITE_BASE_API`        | 签名接口            |
| `VITE_BASE_IMAGE_PATH` | 拼接可访问 URL 前缀 |
