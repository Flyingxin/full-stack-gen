# 12a 支付 / VIP 实现契约（可选）

> 用户点名支付/VIP 时落地。原则见 [12](./12-pay-vip.md)。**未点名不生成。**

## 1. Store

```ts
// src/store/pay.ts
import { defineStore } from 'pinia'
import { ref } from 'vue'

export type PayPlan = 'year' | 'month' // 按产品扩展

export const usePayBox = defineStore('payBox', () => {
  const isVisible = ref(false)
  const preferredPlan = ref<PayPlan>('year')

  const open = (plan: PayPlan = 'year') => {
    preferredPlan.value = plan
    isVisible.value = true
  }
  const close = () => {
    isVisible.value = false
  }
  return { isVisible, preferredPlan, open, close }
})
```

## 2. 挂载与调用

```text
layout/index.vue → <Pay />
任意页：
  import { usePayBox } from '@/store/pay'
  usePayBox().open('year')
```

```ts
// 可选：权益不足时
import { RequestEnums } from '@/enums/http'
// catch (e) { if (e.code === RequestEnums.BUYVIP) usePayBox().open() }
```

## 3. 弹层内逻辑要点

```ts
// components/Pay/index.vue（契约）
// 1. watch isVisible → 拉商品列表 / 创建订单
// 2. 展示支付二维码或跳转
// 3. pollOrder(orderId) until SUCCESS | FAIL | timeout
// 4. SUCCESS → loginStore.updateUserInfo() → close()
// 5. unmount / close → clearInterval
```

订单 API 示例（以后端为准）：

```ts
// src/api/order.ts / vip.ts
export const createOrder = (data: Record<string, unknown>) => request.post('/order', data)
export const fetchOrderStatus = (id: string | number) => request.get(`/order/${id}`)
```

## 4. 铁律

1. 轮询必须可取消；关闭弹层即停。
2. 成功以服务端订单状态为准。
3. 刷新 VIP 用 `updateUserInfo` 或专用权益接口。
4. 不在多个页面复制 Pay DOM。

## 5. 成熟度自检

- [ ] 单一 payStore + layout 挂载
- [ ] open/close API 稳定
- [ ] 轮询可清理
- [ ] 成功刷新用户权益
- [ ] 未点名未生成
