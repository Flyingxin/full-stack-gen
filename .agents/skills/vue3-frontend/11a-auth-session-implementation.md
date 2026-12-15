# 11a 登录与会话实现契约（可选）

> 用户点名登录/会话时，按确认的子集落地。原则见 [11](./11-auth-session.md)。**未点名不生成。**

## 1. API（按子集裁剪）

```ts
// src/api/login.ts — 按需保留函数
import request from '@/utils/request'

export const login = (data: Record<string, unknown>) => request.post('/auth/login', data)
export const registerByMobile = (data: Record<string, unknown>) => request.post('/auth/login/mobile', data)
export const fetchLoginQR = (params: Record<string, unknown>) => request.get('/auth/wechat/qrcode', params)
export const fetchUserInfo = () => request.get('/auth/me', {})
export const logout = (data: Record<string, unknown> = {}) => request.post('/auth/logout', data)
export const smsVerifyCode = (data: Record<string, unknown>) => request.post('/sms/verifyCode', data)
export const resetPassword = (data: Record<string, unknown>) => request.put('/auth/password/reset', data)
```

## 2. Store 契约

```ts
// src/store/login.ts（要点，非全量）
export const useLoginStore = defineStore('login', {
  state: () => ({
    isShowScan: false,
    userInfo: {} as Record<string, unknown>
    // 按需：isShowLoginByPassword / isShowReset / invitedCode / channel …
  }),
  getters: {
    getIsShowScan: (s) => s.isShowScan,
    getUserInfo: (s) => s.userInfo,
    getIsVip: (s) => (s.userInfo as any)?.userLevel === 'VIP'
  },
  actions: {
    setIsShowScan(v: boolean) {
      this.isShowScan = v
    },
    setUserInfo(res: { token?: { accessToken: string }; user?: unknown }, _msg?: string) {
      const token = res.token?.accessToken
      if (token) localStorage.setItem('token', token)
      if (res.user) {
        this.userInfo = res.user as any
        localStorage.setItem('userInfo', JSON.stringify(res.user))
      }
    },
    removeUserInfo() {
      this.userInfo = {}
      localStorage.removeItem('token')
      localStorage.removeItem('userInfo')
    },
    async updateUserInfo() {
      const res = await fetchUserInfo()
      this.userInfo = (res as any).data
      localStorage.setItem('userInfo', JSON.stringify((res as any).data))
    },
    async setLogout() {
      try {
        await logout({})
      } finally {
        this.removeUserInfo()
        // 清理非 fixed_* 的本地缓存（按项目约定）
      }
    }
  },
  persist: true
})
```

## 3. 门面 Hook

```ts
// src/hooks/useLogin.ts
import { useLoginStore } from '@/store/login'

export default function useLogin() {
  const loginStore = useLoginStore()
  return {
    showLogin: () => loginStore.setIsShowScan(true),
    closeLogin: () => loginStore.setIsShowScan(false)
  }
}
```

## 4. 与拦截器联动（05）

```ts
// request 错误分支（示意）
if (httpStatus === 401 || bodyCode === 401) {
  loginStore.removeUserInfo()
  loginStore.setIsShowScan(true) // 策略 B
}
```

## 5. UI 挂载

```text
layout/index.vue
  └─ <LoginDialog />  // 内含扫码 / 密码 / 短信 Tab（按子集）
```

业务页：`useLogin().showLogin()`，禁止到处复制弹层 DOM。

## 6. 扫码子集

依赖 09a：`mp_login` / `mp_login_rst` → `setUserInfo`。

## 7. 成熟度自检

- [ ] Token 单一键 + 仅 store 写入
- [ ] showLogin 门面；layout 单点挂载
- [ ] 401（HTTP 与 body.code）清态并打开登录
- [ ] 未点名的登录方式未实现
- [ ] 退出保留 fixed\_\*（若项目需要）
