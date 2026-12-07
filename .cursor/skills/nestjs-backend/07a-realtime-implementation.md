# 07a 实时推送实现契约（可选）

> 用户提到扫码登录等待、站内信实时到达等时落地。原则见 [07-realtime.md](./07-realtime.md)。  
> **本仓默认不建 WebSocketGateway**；只实现 emitter。  
> 若只说「扫码登录」：必要时提示发码/scene、外部 WS 网关、emitter Redis 是否已具备；缺一则先确认方案再改代码。

## 1. 依赖与配置

```bash
# package: socket.io-emitter
```

```env
SOCKET_IO_EMITTER_REDIS_HOST=
SOCKET_IO_EMITTER_REDIS_PORT=
SOCKET_IO_EMITTER_REDIS_DB=0
```

与业务 `REDIS_*`、`BULL_REDIS_*` 分离（至少分 DB）。

引入前架构提醒：需要**已存在的 WS 网关**订阅同一 Redis；否则客户端收不到。

## 2. 常量

```ts
export const SOCKET_PREFIX = {
  MP_LOGIN: (key: string) => `MP_LOGIN_${key}`,
  USER: (key: string) => `USER_${key}`,
};

export const SOCKET_TYPE = {
  MP_LOGIN: 'mp_login',
  USER: 'user',
};

export const WS_EVENTS = {
  MP_LOGIN_RST: 'mp_login_rst',
  // 按域扩展，禁止业务里硬编码字符串
};
```

## 3. Emitter Service

```ts
import * as IO from 'socket.io-emitter';

@Injectable()
export class SocketIoEmitterService {
  private readonly io: ReturnType<typeof IO>;

  constructor(config: ConfigService) {
    this.io = IO({
      host: config.get('SOCKET_IO_EMITTER_REDIS_HOST'),
      port: config.get('SOCKET_IO_EMITTER_REDIS_PORT'),
      db: config.get('SOCKET_IO_EMITTER_REDIS_DB') || 0,
    });
  }

  publish(
    key: string,
    event: string,
    data: Record<string, any>,
    type = SOCKET_TYPE.MP_LOGIN,
  ): void {
    if (type === SOCKET_TYPE.USER) {
      this.io.of('/').to(SOCKET_PREFIX.USER(key)).emit(event, data);
      return;
    }
    this.io.of('/').to(SOCKET_PREFIX.MP_LOGIN(key)).emit(event, data);
  }
}
```

在 SharedModule（或独立 RealtimeModule）providers + exports；**仅当需求触发时注册**。

## 4. 扫码登录推送用法

```ts
// 成功
const token = await this.createToken(user);
this.emitter.publish(scene, WS_EVENTS.MP_LOGIN_RST, {
  user: userDto,
  token: { accessToken: token.accessToken, expiresIn: token.expiresIn },
});

// 失败（同一事件名，带 message）
this.emitter.publish(scene, WS_EVENTS.MP_LOGIN_RST, {
  message: '该微信号已绑定其他手机号',
});
```

约定：

1. HTTP 只负责发码、存 scene（Redis TTL）、签发 token。  
2. 客户端连**外部网关**，加入房间 `MP_LOGIN_${scene}`。  
3. 服务端 `publish(scene, …)`；网关转发 `mp_login_rst`。  
4. scene 一次性；TTL 过期作废。

## 5. 成熟度自检

- [ ] 未在业务 Nest 应用内建 Gateway（除非架构决策明确同仓）
- [ ] 事件名/房间前缀在常量文件
- [ ] Emitter Redis 与网关一致
- [ ] 成功/失败载荷文档化；不含密钥
- [ ] 按 00 做过架构提醒
