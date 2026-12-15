# 04a 必备代码实现契约

> **本章目的**：只靠 `nestjs-backend` 也能写出与现有工程同构的「成熟」必备后端代码。  
> 下列片段从本仓库 `apps/libs` / 典型 Controller 抽象而来，可直接落到新项目（类名可保留）。  
> Redis / Bull / OSS / Sys RBAC **不在本章**；需要时再读可选章。

## 1. 全局注册（SharedModule 最小集）

必备只注册这些（不要为规范完整性挂 Redis/Bull）：

```ts
// apps/libs/shared/shared.module.ts（最小示意）
providers: [
  { provide: APP_FILTER, useClass: AllExceptionsFilter },
  {
    provide: APP_PIPE,
    useValue: new ValidationPipe({ whitelist: true, transform: true }),
  },
  { provide: APP_INTERCEPTOR, useClass: ReponseTransformInterceptor },
  // 若用 Prisma：再注册 PrismaClientExceptionFilter
]
```

`main.ts` 必备动作（含**局域网监听**，见 03）：

```ts
dotenv.config({ path: `.${process.env.NODE_ENV || 'development'}.env` });
// ...
app.setGlobalPrefix('/api/');
app.enableCors(); // 局域网前端跨域需要
app.useGlobalInterceptors(new ClassSerializerInterceptor(app.get(Reflector)));

const port = Number(configService.get('PORT') ?? process.env.PORT ?? 3000);
const host = configService.get('HOST') ?? process.env.HOST ?? '0.0.0.0';
await app.listen(port, host);
console.info(`server listening on http://${host}:${port}`);
```

环境：

- `ConfigModule.forRoot({ envFilePath: [\`.${process.env.NODE_ENV || 'development'}.env\`] })`
- 开发 env 必备：`HOST=0.0.0.0`、`PORT=<端口>`（只绑 localhost 视为不符合本地开发规范）

---

## 2. 统一响应 `AjaxResult`

**契约**

| 项 | 值 |
| -- | -- |
| 成功 `code` | `200` |
| 文案字段 | `msg`（成功拦截器里常用 `'ok'`） |
| 错误 | `AjaxResult.error(msg, code)` |

**包装规则（必须实现一致）**

1. `data` 为 `null`/`undefined`、基本类型、**数组**，或 `@WrapData()` → 包成 `{ data }`  
2. `data` 为对象且 **自身可枚举 key ≤ 2** → **展开**到根上（与 `code`/`msg` 同级）  
3. 对象 key **> 2** → 包成 `{ data }`  
4. `@Keep()` → **整段跳过**本拦截器，原样返回（SSE/文件流/特殊协议）

参考实现：

```ts
export class AjaxResult {
  readonly code: number;
  readonly msg: string;
  [key: string]: any;

  constructor(code, msg, data) {
    this.code = code;
    this.msg = msg;
    Object.assign(this, data);
  }

  static success(data?: any, msg = '操作成功', shouldWrap = false) {
    let newData = undefined;
    if (typeof data !== 'object' || data instanceof Array || shouldWrap) {
      newData = { data };
    } else if (data && Object.keys(data).length <= 2) {
      newData = data;
    } else {
      newData = { data };
    }
    return new AjaxResult(200, msg, newData);
  }

  static error(msg = '操作失败', code = 500) {
    return new AjaxResult(code, msg, null);
  }
}
```

**列表推荐返回**（key ≤ 2 时可展开）：

```ts
return { rows, total }; // → { code:200, msg:'ok', rows, total }
```

**单资源推荐**：

```ts
// DataObj 只有 data 一个字段，配合展开规则得到 { code, msg, data }
export class DataObj<A> {
  private data: A;
  constructor(data: A) { this.data = data; }
  static create<A>(data: A) { return new DataObj(data); }
}
// controller: return DataObj.create(entity);
```

---

## 3. 响应拦截器

```ts
@Injectable()
export class ReponseTransformInterceptor implements NestInterceptor {
  constructor(private readonly reflector: Reflector) {}
  intercept(context: ExecutionContext, next: CallHandler): Observable<any> {
    return next.handle().pipe(
      map((data) => {
        const keep = this.reflector.getAllAndOverride<boolean>(KEEP_KEY, [
          context.getHandler(),
          context.getClass(),
        ]);
        if (keep) return data;
        context.switchToHttp().getResponse()
          .header('Content-Type', 'application/json; charset=utf-8');
        const wrap = this.reflector.getAllAndOverride<boolean>(WRAP_DATA_KEY, [
          context.getHandler(),
          context.getClass(),
        ]);
        return AjaxResult.success(data, 'ok', !!wrap);
      }),
    );
  }
}
```

装饰器常量与工厂：

```ts
export const KEEP_KEY = 'common:keep';
export const WRAP_DATA_KEY = 'common:res:wrap:data';
export const PUBLIC_KEY = 'common:publuc'; // 历史拼写可保留，勿随意改字符串

export const Keep = () => SetMetadata(KEEP_KEY, true);
export const WrapData = () => SetMetadata(WRAP_DATA_KEY, true);
export const Public = () => SetMetadata(PUBLIC_KEY, true);
```

---

## 4. 业务异常 `ApiException` + 全局 Filter

### 4.1 ApiException

```ts
export class ApiException extends HttpException {
  private errCode: number;
  constructor(msg: string | number, errCode?: number | string) {
    if (typeof msg === 'number') {
      [msg, errCode] = [errCode, msg]; // 支持 throw new ApiException(400, 'xxx')
    }
    if (errCode && errCode == 401) {
      super(msg as string, 200); // HTTP 仍 200，业务码 401
      this.errCode = 401;
    } else {
      super(msg as string, (errCode ?? 200) as number);
      this.errCode = (errCode ?? 500) as number;
    }
  }
  getErrCode() { return this.errCode; }
}
```

**抛错习惯**

```ts
throw new ApiException('邮件发送过于频繁，请稍后再试');     // 业务码默认 500
throw new ApiException(400, '请输入用户 ID 或手机号');      // 业务码 400
throw new ApiException('抱歉！年度会员才支持哦。', 403);
```

预置错误码表（按域分段，新项目自建，不要空表乱抛魔法数）：

```ts
export const API_ERRORS = {
  USER_VALIDATE_ERROR: new ApiException(401, '用户名或密码错误'),
  USER_NOT_FOUND: new ApiException(10006, '用户不存在'),
  // 10xxx 用户 / 20xxx 订单 / … 按域预留
};
// 使用：throw API_ERRORS.USER_NOT_FOUND;
```

### 4.2 AllExceptionsFilter

```ts
@Catch()
export class AllExceptionsFilter implements ExceptionFilter {
  catch(exception: unknown, host: ArgumentsHost) {
    const res = host.switchToHttp().getResponse<Response>();
    const req = host.switchToHttp().getRequest<Request>();
    if (res.headersSent) return; // SSE/流已写出头时禁止再 json

    const { status, result } = this.errorResult(exception);
    res.header('Content-Type', 'application/json; charset=utf-8');
    res.status(status).json(result);
  }

  errorResult(exception: unknown) {
    const status =
      exception instanceof HttpException
        ? exception.getStatus()
        : HttpStatus.INTERNAL_SERVER_ERROR;
    const code =
      exception instanceof ApiException
        ? exception.getErrCode()
        : status;
    let message: string;
    if (exception instanceof HttpException) {
      const response = exception.getResponse();
      message = (response as any).message ?? response;
    } else {
      message = `${exception}`;
    }
    // ValidationPipe 的 message 可能是 string[]
    if (Array.isArray(message)) message = message.join('; ');
    return {
      status: status > 600 ? 200 : status, // 自定义大业务码时 HTTP 用 200
      result: AjaxResult.error(message, code),
    };
  }
}
```

**前端判读**：以 body.`code` 为准；不要只看 HTTP status（401 业务码时 HTTP 可能是 200）。

---

## 5. DTO 与校验

全局已 `whitelist + transform`，未装饰字段会被剥掉。

**写法 A（class-validator 直写，简单模块推荐）**

```ts
export class CreateArticleDto {
  @IsString() @Matches(/\S/) @MaxLength(200) title: string;
  @IsOptional() @IsString() @MaxLength(2000) summary = '';
  @IsOptional() @Type(() => Number) @IsInt() @Min(0) sortOrder = 0;
}

export class ListQueryDto {
  @IsOptional() @IsString() @MaxLength(200) search?: string;
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) pageNum = 1;
  @IsOptional() @Type(() => Number) @IsInt() @Min(1) @Max(100) pageSize = 20;
}
```

**写法 B（字段工厂装饰器，复杂表单）**：封装 `NumberField` / `StringField` / `*Optional`，内部组合 `ApiProperty` + `class-validator` + `class-transformer`。新项目可移植 `field.decorators.ts`。

**分页 Pipe（可选工具）**

```ts
// pageNum/pageSize → skip/take
data.skip = data.pageNum ? (data.pageNum - 1) * data.pageSize : undefined;
data.take = data.pageSize ?? undefined;
```

路径参数数字：`@Param('id', ParseIntPipe) id: number`。

---

## 6. Controller / Service 分层写法

```ts
@Controller('article')          // 不要写 /api，前缀全局挂
@ApiTags('[API]文章')
export class ArticleController {
  constructor(private readonly service: ArticleService) {}

  @Get()
  list(@Query() query: ListQueryDto) {
    return this.service.list(query); // 返回 { rows, total }
  }

  @Get(':id')
  async detail(@Param('id', ParseIntPipe) id: number) {
    return DataObj.create(await this.service.detail(id));
  }

  @Post()
  @UseGuards(AuthGuard)         // 仅当需要登录
  create(@AuthUser() user: { id: number }, @Body() dto: CreateArticleDto) {
    return DataObj.create(this.service.create(user.id, dto));
  }
}
```

Service 规则：

1. 参数校验失败 / 业务不合法 → `throw new ApiException(...)`  
2. 「不存在」→ 明确文案 + 合适业务码（如 404/10006），不要裸抛 Error  
3. 事务：有多表写时用 Prisma `$transaction` 或项目选定的 Transactional 方案  
4. **不**在 Service 里拼 `AjaxResult`（交给拦截器）

取当前用户：

```ts
export const AuthUser = createParamDecorator((_data, ctx: ExecutionContext) => {
  return ctx.switchToHttp().getRequest().user;
});
```

---

## 7. 用户侧 JWT（条件必备：提到登录才加）

```ts
// jwt.strategy.ts
super({
  jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
  secretOrKey: configService.get('JWT_SECRET_KEY'),
});
async validate({ id: userId, exp, iat, scope }) {
  if (exp - iat <= 0) throw new UnauthorizedException();
  const user = await this.userService.findOne({ id: userId });
  if (!user) throw new UnauthorizedException();
  return user; // 注入 request.user
}

// 签发
const accessToken = await this.jwtService.signAsync({ id: user.id });
return { accessToken, expiresIn };
```

```ts
export const AuthGuard = AuthGuard('jwt'); // @nestjs/passport
```

Controller：`@UseGuards(AuthGuard)` + `@ApiBearerAuth()` + `@AuthUser()`。

---

## 8. 模块组装模板

```ts
@Module({
  imports: [/* 依赖模块 */],
  controllers: [ArticleController],
  providers: [ArticleService],
  exports: [ArticleService], // 仅当其它模块需要
})
export class ArticleModule {}
```

在 `WebModule` imports 中注册。`all-in-one` 只 import `WebModule`，不写业务。

---

## 9. 成熟度自检（必备功能）

实现一个普通 CRUD / 登录 API 前确认：

- [ ] 成功体为 `code=200` + `msg`，且遵守 ≤2 key 展开规则  
- [ ] 业务错误走 `ApiException`，经 Filter 变成 `AjaxResult.error`  
- [ ] 已发送 headers 的流式响应不会被 Filter 再次 `json`  
- [ ] DTO 有校验；多余字段被 whitelist 去掉  
- [ ] Controller 无直操 Prisma；无手写 `AjaxResult.success`  
- [ ] 需登录接口有 Guard；身份来自 `@AuthUser()`，不信 body.userId  
- [ ] 开发环境 `HOST=0.0.0.0` 且 `listen(port, host)`，局域网可访问  
- [ ] 未引入需求外的 Redis/sys/queue/OSS  

---

## 10. 与可选章边界

| 能力 | 是否本章 |
| ---- | -------- |
| AjaxResult / Filter / Pipe / 拦截器 / DTO / 分层 | ✅ |
| 用户 JWT | ✅ 条件 |
| `@Keep` 预留 | ✅（实现点在此；SSE 协议见 08） |
| RepeatSubmit（依赖 Redis） | ❌ 可选 |
| Sys RBAC / Permission | ❌ 可选 05/09 |
| Bull Processor | ❌ 可选 10 |
