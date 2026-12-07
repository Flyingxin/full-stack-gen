# 09a 定时任务管理 — 实现契约（可选）

> **目的**：只靠本章也能写出与现网管理台同成熟度的定时任务页（确认框、启停回滚、loading、日志初始化等）。  
> 原则与裁剪见 [09-monitor-job.md](./09-monitor-job.md)。  
> 片段从本仓库 `views/monitor/job`、`api/monitor/job*` 抽象；**类名/路径可按项目调整**，逻辑不可删。  
> 用户未点名 → 不落地。后端 Path 若不同，只改 `api` 封装，页面逻辑仍按本章。

---

## 0. 落地前确认

```text
□ 完整（任务 + 日志）还是最小（无日志）？
□ 要不要 Cron 生成器组件？
□ 接口是否沿用常见 /monitor/job* ，还是用户自有 OpenAPI？（自有则先映射字段再写）
```

确认前不写业务代码。

---

## 1. API 封装形态（示意，非强制 Path）

按「能力」封装函数；URL 换成项目真实地址即可：

```ts
// list / get / add / update / del
// changeJobStatus(jobId, status)  // status = 变更后的目标值
// runJob(jobId, jobGroup)
// listJobLog / delJobLog / cleanJobLog
```

列表成功消费：`rows` + `total`（或项目统一分页字段，一处适配）。  
详情成功消费：`data` 单条。  
失败：不在业务里重复 toast（走全局 request）。

---

## 2. 页面状态（任务页）

```ts
const loading = ref(true)
const jobList = ref([])
const total = ref(0)
const ids = ref([])
const single = ref(true)   // true = 不允许「改」（0 条或多条）
const multiple = ref(true) // true = 不允许「删」
const open = ref(false)
const title = ref('')
const openView = ref(false)
const openCron = ref(false)
const expression = ref('')

const queryParams = ref({
  pageNum: 1,
  pageSize: 10,
  jobName: undefined,
  jobGroup: undefined,
  status: undefined
})

// 新增默认：status 必须是字符串，与开关 active-value 一致
function resetFormModel() {
  return {
    jobId: undefined,
    jobName: undefined,
    jobGroup: undefined,
    invokeTarget: undefined,
    cronExpression: undefined,
    misfirePolicy: '1',
    concurrent: '1',
    status: '0'
  }
}
```

多选：

```ts
function handleSelectionChange(selection) {
  ids.value = selection.map((i) => i.jobId)
  single.value = selection.length !== 1
  multiple.value = !selection.length
}
```

---

## 3. 列表加载（成熟写法）

```ts
async function getList() {
  loading.value = true
  try {
    const res = await listJob(queryParams.value)
    jobList.value = res.rows
    total.value = res.total
  } finally {
    loading.value = false // 失败也要关；错误已由 request 提示
  }
}

function handleQuery() {
  queryParams.value.pageNum = 1
  getList()
}
```

**不要**只在 `then` 里关 loading（参考旧页的不足，新代码必须 `finally`）。

---

## 4. 启停开关（必做回滚）

```html
<el-switch
  v-model="scope.row.status"
  active-value="0"
  inactive-value="1"
  @change="handleStatusChange(scope.row)"
/>
```

```ts
function handleStatusChange(row) {
  // 此时 row.status 已是拨动后的目标值
  const text = row.status === '0' ? '启用' : '停用'
  proxy.$modal
    .confirm(`确认要"${text}""${row.jobName}"任务吗?`)
    .then(() => changeJobStatus(row.jobId, row.status))
    .then(() => proxy.$modal.msgSuccess(text + '成功'))
    .catch(() => {
      // 取消确认 或 接口失败：拨回原状
      row.status = row.status === '0' ? '1' : '0'
    })
}
```

无确认、无回滚 = 不合格。

---

## 5. 执行一次 / 删除（确认 + 空 catch）

```ts
function handleRun(row) {
  proxy.$modal
    .confirm(`确认要立即执行一次"${row.jobName}"任务吗?`)
    .then(() => runJob(row.jobId, row.jobGroup))
    .then(() => proxy.$modal.msgSuccess('执行成功'))
    .catch(() => {}) // 取消不提示失败；接口失败已全局提示
}

function handleDelete(row) {
  const jobIds = row?.jobId ?? ids.value
  proxy.$modal
    .confirm(`是否确认删除定时任务编号为"${jobIds}"的数据项?`)
    .then(() => delJob(jobIds))
    .then(() => {
      getList()
      proxy.$modal.msgSuccess('删除成功')
    })
    .catch(() => {})
}
```

---

## 6. 新增 / 修改 / 提交

```ts
const rules = {
  jobName: [{ required: true, message: '任务名称不能为空', trigger: 'blur' }],
  invokeTarget: [{ required: true, message: '调用目标字符串不能为空', trigger: 'blur' }],
  cronExpression: [{ required: true, message: 'cron执行表达式不能为空', trigger: 'change' }]
}

function handleAdd() {
  form.value = resetFormModel()
  proxy.resetForm?.('jobRef')
  open.value = true
  title.value = '添加任务'
}

function handleUpdate(row) {
  form.value = resetFormModel()
  const id = row?.jobId ?? ids.value
  getJob(id).then((res) => {
    form.value = res.data
    open.value = true
    title.value = '修改任务'
  })
}

function submitForm() {
  proxy.$refs.jobRef.validate((valid) => {
    if (!valid) return
    const req = form.value.jobId != null ? updateJob(form.value) : addJob(form.value)
    req.then(() => {
      proxy.$modal.msgSuccess(form.value.jobId != null ? '修改成功' : '新增成功')
      open.value = false
      getList()
    })
  })
}
```

详情：`getJob` → 只读弹窗；失败态不打开。

---

## 7. Cron 生成器（可选）

```ts
function handleShowCron() {
  expression.value = form.value.cronExpression
  openCron.value = true
}
function crontabFill(value) {
  form.value.cronExpression = value
}
```

Dialog 建议 `destroy-on-close`。未点名 Cron UI → 只保留手输。

---

## 8. 调度日志页（完整集才做）

### 8.1 初始化（禁止打两遍列表）

```ts
async function init() {
  const jobId = route.params?.jobId
  if (jobId !== undefined && jobId != 0 && jobId !== '0') {
    const res = await getJob(jobId)
    queryParams.value.jobName = res.data.jobName
    queryParams.value.jobGroup = res.data.jobGroup
  }
  await getList() // 只在这里拉列表一次
}
init()
```

从任务行：`router.push('.../job-log/index/' + jobId)`；全部日志用 `0`。

### 8.2 清空 / 删除日志

与任务删除相同模式：确认 → API → 成功刷新 + toast；`catch (() => {})`。

### 8.3 详情

用当前行打开 Dialog；失败状态展示 `exceptionInfo`。

### 8.4 关闭

有页签：`proxy.$tab.closeOpenPage({ path: '/monitor/job' })`；否则 `router.push` 回任务页。

---

## 9. 枚举与开关（写死一致性）

| 含义 | 值 | 开关 |
|------|-----|------|
| 正常运行 | `'0'` | active-value |
| 暂停 | `'1'` | inactive-value |
| 允许并发 | `'0'` | |
| 禁止并发 | `'1'` | 新增默认 |
| misfire 立即执行 | `'1'` | 新增默认 |

字典有则 `useDict('sys_job_group','sys_job_status')`；无则本地 options，**值必须同上**。

---

## 10. 权限（仅当项目启用按钮权限）

按钮挂：`monitor:job:query|add|edit|remove|export|changeStatus`；列表/菜单：`list`。  
未启用权限方案 → 不生成 `v-hasPermi`。

---

## 11. 导出（可选）

```ts
proxy.download('monitor/job/export', { ...queryParams.value }, `job_${Date.now()}.xlsx`)
```

URL 随后端改；模式不变。

---

## 12. 成熟度自检（生成后必过）

- [ ] 未点名需求时无本模块文件  
- [ ] 列表失败也会结束 loading（`finally`）  
- [ ] 启停有确认；取消/失败 **回滚** switch  
- [ ] 执行/删除/清空有确认；取消无成功 toast  
- [ ] 成功提示只在成功链；失败不双 toast  
- [ ] 新增默认 `status:'0'`、`concurrent:'1'`、`misfirePolicy:'1'`  
- [ ] 表单三字段必填校验后再提交  
- [ ] 日志集：按 jobId 预填且 **只请求一次** getList  
- [ ] 自有后端时只换 api 映射，未删回滚/确认逻辑  
