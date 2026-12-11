# 09a 对象存储实现契约（可选）

> 用户提到上传、直传、大文件、私有读 URL 时落地。原则见 [09-feature-module.md](./09-feature-module.md) 文件小节。  
> 引入前提醒：新增 OSS/MinIO 配置与 CORS；密钥不进日志。  
> 若只说「能上传就行」：必要时提示直传签名、类型/大小限制、保存前 HEAD、读 URL 时效；确认后再做。

## 1. 配置

```env
ALI_OSS_REGION=
ALI_OSS_KEY=
ALI_OSS_SECRET=
ALI_OSS_BUCKET=
# 或 MinIO / STORAGE_TYPE 等，项目选定一种主存储
```

## 2. 核心 Service（Ali OSS 示例）

```ts
@Injectable()
export class ExAliOssService {
  // 持有 ali-oss Client：this.aliOss

  /** 临时签名 URL（上传 PUT 或下载 GET） */
  signatureUrl(name: string, opts = { expires: 3600, method: 'PUT' }): string {
    return this.aliOss.signatureUrl(name, opts);
  }

  /**
   * PostObject 直传策略（浏览器 multipart）
   * 返回：endpoint, accessKeyId, policy, signature, startsWith/key 约束
   */
  signature(dirPath: string, expireSeconds: number): {
    signature: string;
    accessKeyId: string;
    endpoint: string;
    policy: string;
    startsWith: string;
  } {
    // policy: content-length-range + starts-with $key
    // HMAC-SHA1(secret, policyBase64)
  }
}
```

SharedModule 仅在有上传需求时 providers + exports。

## 3. 上传签名 API

```ts
@Controller('oss') // → /api/oss
export class OssController {
  @Post('signature')
  @UseGuards(AuthGuard)
  signature(@AuthUser() user: { id: number }, @Body() dto: { fileName: string }) {
    // startsWith 建议带 userId / 日期，防越权覆盖
    return this.ossService.createPostSignature(user.id, dto.fileName);
  }
}
```

管理端：

```ts
@Controller('sys/oss')
export class SysOssController {
  @Post('signature')
  // @RequiresPermissions(...) 按模块需要
  signature(@User() user, @Body() dto: CreateSignatureDto) {
    return this.ossService.aliOssSignature(user.userId, dto.fileName);
  }
}
```

业务定制（精确 key + 大小/后缀限制）可在 feature `*-assets.service` 内自算 policy（`eq $key`），不要用过宽的 `starts-with`。

## 4. 保存前 HEAD 校验

```ts
async assertObject(key: string) {
  try {
    const result = await this.oss.aliOss.head(key, { timeout: 20_000 });
    // 校验 size、Content-Type 与扩展名一致
    return result;
  } catch (e) {
    if (e?.status === 404) throw new ApiException(400, '文件不存在，请重新上传');
    throw new ApiException(503, '存储校验超时，请重试');
  }
}
```

发布/保存事务：**先 HEAD 成功再写库**。

## 5. 对外可读 URL

```ts
url(key: string, expires = 3600): string {
  const signed = this.oss.aliOss.signatureUrl(key, { expires, method: 'GET' });
  // 如需固定公网 endpoint，替换 host
  return signed;
}
```

规则：

- 短时签名；客户端重新拉详情，禁止永久缓存  
- **禁止**把签名 URL 写入日志或提交仓库  
- 库内可存稳定无签名原址或 objectKey；展示时再签名

## 6. 直传流程（前后端）

```text
1. POST /api/.../signature { fileName } → policy 字段
2. 浏览器 multipart 直传 OSS（不经业务服务器收字节）
3. 前端把 objectKey / sourceUrl 提交业务保存接口
4. 服务端 HEAD 校验后落库
```

表单常见字段：`key` `policy` `OSSAccessKeyId` `signature` `success_action_status=204` `file`。

## 7. 成熟度自检

- [ ] 签名有过期、大小、前缀/精确 key 约束
- [ ] 保存前 HEAD；超时返回可重试错误
- [ ] 公私读策略清晰；预览 URL 有时效
- [ ] CORS 已配管理端/用户端来源
- [ ] 密钥与签名 URL 不进日志
