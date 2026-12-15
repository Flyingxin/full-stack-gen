# 09a WebSocket 前端实现契约（可选）

> 用户点名扫码/实时推送时落地。原则见 [09](./09-realtime-ws.md)。  
> **未点名 → 不生成下列文件与依赖用法。**

## 1. 常量

```ts
// src/const/ws.ts
export const WsEmit = {
  MpLogin: 'mp_login'
} as const

export const WsEvent = {
  MpLoginResult: 'mp_login_rst'
} as const

export type MpLoginResult =
  | { token: { accessToken: string; expiresIn?: number }; user?: unknown; message?: never }
  | { message: string; token?: never }
```

## 2. 铁律

1. `socket.io-client`（或项目统一客户端）只经 `useSocket` / `createSocket` 创建。
2. `transports: ['websocket']`（与网关约定一致时）。
3. `onBeforeUnmount` 关闭连接；切场景先 `close` 再开。
4. 结果事件：有 `token.accessToken` → 走登录成功；否则 Toast `message`。
5. Token 写入只走 `loginStore.setUserInfo`（见 11a），禁止各处 `localStorage` 散写。

## 3. Hook 模板

```ts
// src/hooks/useSocket.ts
import { onBeforeUnmount, shallowRef } from 'vue'
import socketIo, { type Socket } from 'socket.io-client'

export function useSocket() {
  const socket = shallowRef<Socket | null>(null)

  const connect = (opts?: { query?: Record<string, string> }) => {
    disconnect()
    const url = import.meta.env.VITE_WS_API
    if (!url) throw new Error('VITE_WS_API missing')
    socket.value = socketIo.connect(url, {
      transports: ['websocket'],
      timeout: 300_000,
      reconnectionDelay: 500,
      reconnectionDelayMax: 1000,
      ...opts
    })
    return socket.value
  }

  const disconnect = () => {
    socket.value?.close()
    socket.value = null
  }

  onBeforeUnmount(() => disconnect())
  return { socket, connect, disconnect }
}
```

## 4. 扫码登录用法（成熟）

```ts
// 伪代码：QR 组件内
import { WsEmit, WsEvent, type MpLoginResult } from '@/const/ws'
import { fetchLoginQR } from '@/api/login'
import { useLoginStore } from '@/store/login'
import { useSocket } from '@/hooks/useSocket'

const loginStore = useLoginStore()
const { connect, disconnect } = useSocket()
const scene = `web#${randomId()}`

const qr = await fetchLoginQR({ scene, channel: loginStore.getChannel, inviteCode: loginStore.getInvitedCode })
const qrUrl = qr.data.url

const s = connect()
s.on('connect', () => {
  s.emit(WsEmit.MpLogin, { scene: decodeURIComponent(scene) })
})
s.on(WsEvent.MpLoginResult, async (res: MpLoginResult) => {
  if ('token' in res && res.token?.accessToken) {
    loginStore.setUserInfo(res as any)
    loginStore.setIsShowScan(false)
    await loginStore.updateUserInfo?.()
  } else {
    ElMessage.error((res as any).message || '登录失败')
  }
})
// unmount → disconnect()
```

## 5. 成熟度自检

- [ ] 事件名在 `const/ws`
- [ ] 有 connect/disconnect；卸载关闭
- [ ] 成功/失败载荷分支清晰
- [ ] 登录态只经 loginStore
- [ ] 未点名需求时未引入本模块代码
