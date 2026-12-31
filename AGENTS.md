# 鹿了么（luleme）· AGENTS.md

> 本文件约束在本仓库工作的 AI Agent 与人类贡献者。动手前先读本文件与 [`docs/命名与版本规范.md`](docs/命名与版本规范.md)。
> 规则优先级：**用户当轮明确要求 > 本文件 > `CONTRIBUTING.md` > 代码现状**。涉及隐私红线与仓库安全的条款不可通过口头授权绕过。

## 1. 项目

「鹿了么」是一款 HarmonyOS NEXT 本地私密健康记录应用（ArkTS + ArkUI 声明式，Stage 模型）。

| 项 | 值 |
| --- | --- |
| 仓库 | https://github.com/Lobing11/luleme-HarmonyOS （公开，MIT） |
| 工程目录 | `luleme` |
| 应用显示名 | `鹿了么` |
| `bundleName` | `com.luleme.app`（发布后不可更改） |
| `vendor` | `luleme` |
| 模块 / 主 Ability | `entry` / `EntryAbility` |
| 平台 | HarmonyOS 26 / API 26（`compatibleSdkVersion` 与 `targetSdkVersion` 均为 `26.0.0`） |
| 当前版本 | `1.5.0`（`versionCode 1000500`，`buildVersion "7"`），唯一来源 `AppScope/app.json5` |
| 最近验证真机 | MRT-AL10 / HarmonyOS 26 / API 26（各版验证记录见 `docs/版本更新说明-v*.md`） |

### 隐私红线（不可协商）

- **不得新增任何网络权限或联网能力**：`entry/src/main/module.json5` 不得声明 `ohos.permission.INTERNET`；不得引入上传、云同步、统计、崩溃上报 SDK；不得在代码中发起任何网络请求。
- 所有数据仅保存在设备本地：记录存于 `luleme.db` 的 `records` 表（RelationalStore），设置存于 Preferences 文件 `luleme_settings`。
- 现有权限仅三项且均为 `system_grant`：`ACCESS_BIOMETRIC`、`PUBLISH_AGENT_REMINDER`、`PRIVACY_WINDOW`。新增任何权限前必须先向用户说明理由并取得明确同意，同时更新 `docs/上架准备.md`。
- PIN 仅以「随机盐 + SHA-256 哈希」存储，不保存明文；日志、提示、提交信息、文档中不得出现 PIN、盐、哈希、签名密码等敏感值。
- 用户数据、备份文件（`luleme_backup_YYYYMMDD-HHmm.json`）不得外发或复制到仓库。

## 2. 环境、构建与验证

本机已核对的工具路径（不在 PATH 中的一律写全路径）：

- DevEco Studio 26.x：`D:\DevEco Studio`
- HarmonyOS SDK（API 26）：`D:\DevEco Studio\sdk\default`
- `hdc`：`D:\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe`
- hvigor：`D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat`；配套 Node：`D:\DevEco Studio\tools\node`
- 工程未提交 hvigor wrapper；不要用全局或裸 `hvigorw`（会尝试到 `%USERPROFILE%\.hvigor` 拉取依赖）。
- 若换机后路径不同，先确认工具存在再执行，并在回报中说明实际路径。

常用命令（来自历史构建记录；执行时如实记录结果，不预设成功）：

```bat
:: debug 构建
"D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat" --mode module -p product=default -p module=entry@default -p buildMode=debug clean assembleHap --no-daemon

:: release 构建
"D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat" --mode module -p product=default -p module=entry@default -p buildMode=release assembleHap --no-daemon

:: 安装到真机（使用签名产物）
"D:\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" install -r entry\build\default\outputs\default\entry-default-signed.hap

:: 查看应用日志
"D:\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe" shell hilog | findstr luleme
```

- 构建产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`（无签名）或 `entry-default-signed.hap`（已签名）；`pack.info` 可用于核对 `versionName` / `versionCode`。
- 本地单元测试：`entry/src/test/LocalUnit.test.ets`（hypium），覆盖 `logic/` 纯函数。`CONTRIBUTING.md` 记录的命令为 `hvigorw --mode module -p product=default test --no-daemon`；若命令行环境不可用，以 DevEco Studio 运行 `entry/src/test` 的结果为准，并在回报中注明运行方式。
- 真机验证无法执行时（无设备 / 无签名），必须如实写「未真机实测」，不能写成已通过。

## 3. 鸿蒙开发：先查 skill，再查 SDK，不凭记忆写 API

### 3.1 强制流程

1. 任何 HarmonyOS / ArkTS / ArkUI / `.ets` / 工程配置（`module.json5`、`build-profile.json5`、`app.json5`）相关工作，**动手前先加载 `harmony-router` skill**，按它的路由表加载对应专项 skill，再读代码、下结论。
2. **遇到任何不清楚的地方必须停下查证**，不得靠模型记忆或网上教程猜测。以下情形一律先查：API 是否存在及签名、权限名与授权级别、组件 / 修饰器是否支持当前 API 版本、Kit 导入路径、构建参数、错误码含义、SDK 行为。
3. 查证顺序：**已加载的 `harmony-*` skill → 本机 SDK 声明文件（`D:\DevEco Studio\sdk\default` 下的 `.d.ts` / API 目录）→ 华为官方文档**。最终以当前 SDK 与真机实测为准。
4. 若对应 skill 当前不可用或加载失败，先向用户说明，再退回 SDK 声明文件与官方文档查证，仍不得凭记忆编写。
5. 若 skill 描述与本机 SDK / 真机实测冲突：以 SDK 与实测为准，把冲突点与依据（API 名、错误码、日志、SDK 文件路径）写进回报或版本说明的「验证记录」，不要悄悄绕过。
6. 结论落地时注明依据：文档或说明中引用 API 时带上权限名、错误码、来源文件或实测日志。

### 3.2 专项 skill 对照

| 任务 | 优先加载的 skill |
| --- | --- |
| 任务路由（任何鸿蒙任务的入口） | `harmony-router` |
| 编写 / 修改 `.ets`，ArkTS 严格模式报错 | `harmony-arkts-language` |
| 组件用法（Text / Button / List / Tabs / bindSheet 等） | `harmony-arkui-components` |
| 布局、安全区、响应式适配 | `harmony-arkui-layout` |
| 状态管理（@State / @Prop / @Link / @StorageLink / AppStorage） | `harmony-state-management` |
| 页面路由与 NavDestination | `harmony-navigation` |
| Preferences / RDB / 本地存储 | `harmony-storage` |
| 权限、提醒、通知、Ability 生命周期、深色模式 | `harmony-platform-capabilities` |
| 对话框、动画、手势 | `harmony-dialogs-animation-gesture` |
| 构建、签名、单测、报错排查 | `harmony-build-sign-test` |
| 崩溃、白屏、冻屏、日志与性能诊断 | `harmony-debug-dfx` |
| 发版、版本号、上架、升级兼容 | `harmony-release-maintenance` |

其余 harmony 系列 skill 在任务命中时同样适用。

### 3.3 平台约束

- 本工程是 **API 26**。不要照搬 HarmonyOS 5.x / 6.x 或 API 12–20 教程里的参数、SDK 版本号、已废弃 API。
- API 26 新特性（如 HDS 沉浸光感 `hdsMaterial`、`systemMaterialEffect`、`UI Material`、`HdsNavigation` / `HdsTabs`）必须保留运行时能力判断与降级路径（参考 `MaterialUtil.ets` / `MaterialConfig.ets`），低端设备或关闭材质时不能崩溃或白屏。
- 运行时是纯 ArkTS，没有 Node 运行时：业务代码不得使用 Node 内置模块。Node / PowerShell 仅用于 `tools/` 下脚本。
- 深色模式与浅色模式都要检查：颜色来自 `resources/base/element/color.json` 与 `resources/dark/element/color.json`，修改颜色必须两份同步。

## 4. 架构与代码约定

目录：`entry/src/main/ets/`

| 目录 | 职责 |
| --- | --- |
| `entryability/` | Ability 入口：数据层初始化、设置就绪、窗口隐私模式、后台置锁、启动时遗留清理 |
| `formability/` | 桌面速记卡片扩展 Ability（`QuickFormAbility`：生成并移除卡片 ticket） |
| `widget/` | 桌面速记服务卡片 UI（`QuickCard`） |
| `common/` | 常量与路由名（`Constants.ets`）、设计 token（`DesignTokens.ets`）、材质配置与工具（`MaterialConfig.ets` / `MaterialUtil.ets`）、窗口与安全区（`WindowUtil.ets` / `SafeAreaUtil.ets`） |
| `model/` | 数据模型与纯格式化 / 校验（`RecordModel.ets`） |
| `data/` | 数据访问单例：`RecordRepository`（RDB）、`SettingsStore`（Preferences） |
| `logic/` | 纯函数与系统能力封装：统计（`StatsCalculator` / `StatsRange`）、日历（`CalendarUtil`）、安全（`SecurityUtil`）、提醒（`ReminderScheduler`） |
| `components/` | 可复用 UI 组件（`CalendarHeatmap`、`TrendChart`、`StatTile`、`EmptyState`、`NavIconButton`） |
| `pages/` | `Index.ets`（首页 + 日历 / 统计 / 设置三个 Tab）、`Stats.ets`（导出 `StatsPage`）、`Settings.ets`（导出 `SettingsPage`）、`RecordEdit.ets`、`Lock.ets`、`YearBook.ets`（年度报告，NavDestination 子页） |

约定：

1. 页面不直接写 SQL，不直接持有 `preferences.Preferences`；数据读写走 `RecordRepository` / `SettingsStore` 单例。
2. 统计、日历、区间、校验类计算一律写进 `logic/` 纯函数：不读系统时间（`now` 由调用方传入）、不做 IO、不引用 UI 类型，并同步在 `entry/src/test/LocalUnit.test.ets` 补用例。
3. 写库后通过 `RecordRepository` 的变更广播（`subscribe` / `unsubscribe`，成对出现）驱动页面刷新，不依赖重启或手动刷新。
4. 颜色只走 `$r('app.color.xxx')`；尺寸、间距、圆角优先使用 `DesignTokens.ets` 或具名常量，不散落魔法数字。
5. 跨页共享状态走 AppStorage 键（新键以 `luleme_` 前缀 + snake_case，见命名规范 §4），页面用 `@StorageLink` 响应；不要新增未登记的裸字符串键。
6. 隐私相关功能（应用锁、防截屏、生物识别、定时提醒）改动时必须同时考虑：升级兼容（旧键一次性清理，参考 `clearLegacyGeshen()`）、失败回滚与可诊断日志、真机验证路径。
7. ArkTS 严格模式：不用 `any` / `unknown`（必要时显式 `as` 到已声明类型）；对象字面量必须有已声明接口类型；回调参数写类型；不用动态属性访问；不用 Node 内置模块。
8. 复用优先：先看 `components/`、`common/`、`logic/` 是否已有能力，不重复造轮子；不在未要求时顺手重构无关页面。
9. 不引入新的三方依赖 / 库，除非用户明确同意并说明理由（当前仅用系统 Kit 与 hypium / hamock）。
10. 最小改动：只改与任务相关的文件；发现的相邻问题记录并在回报中说明，不扩大范围。
11. 注释写「为什么」并用中文；新文件顶部沿用 `鹿了么 - xxx` 模块头注释；日志规范见命名规范 §6。

## 5. 工作流

0. **先读再动**：`README.md`、本文件、`docs/命名与版本规范.md`；调试或改颜色读 `docs/调试与修改指南.md`；上架相关读 `docs/上架准备.md`；发版读最近一份 `docs/版本更新说明-v*.md`（当前为 `v1.3.1`）。
1. 先执行 `git status --short` 确认工作区状态。工作区可能已有用户未提交的改动（本地签名配置、在研功能等），**不得覆盖、回退、stash 或顺手一并提交**。
2. 遇到鸿蒙相关不确定点，按 §3 先加载 skill、查 SDK，再制定方案。
3. 计划 → 实施 → 验证：改动后执行相称的验证（构建、单测、真机操作与日志）；**没有执行过的验证不得写成「已通过」**，无法执行的写明原因与影响。
4. 回报内容：改动文件清单、实际执行的验证与观察结果、未验证项与已知遗留、需要用户决策的事项。风险与不确定如实说明。
5. **未经用户明确要求，不执行 `git commit`、`git push`、打 tag、创建 release 或修改远端**。提交前用 `git diff --cached` 逐项自查，禁止把密码、签名材料、产物、本地配置带入提交。
6. 不得声称「已修复」「已测试」「性能提升」而没有对应工具输出；不得凭印象描述 API 行为。
7. 用户要求与规则冲突时：先指出冲突与风险；涉及隐私红线（新增网络权限、上传数据、泄露凭据）必须拒绝并给出替代方案。

## 6. 发布流程与版本说明

版本号公式、字段语义、文件与标签命名细则见 [`docs/命名与版本规范.md`](docs/命名与版本规范.md)。

### 6.1 发版检查清单

1. 功能 / 修复已在真机或单测验证，验证结论可复查；工作区未混入本地签名配置（§7）。
2. 修改 `AppScope/app.json5`：`versionName` 按 SemVer 递增，`versionCode` 按公式换算，`buildVersion` 在上一次基础上 +1。
3. 新建 `docs/版本更新说明-vX.Y.Z.md`（结构见 §6.3）。
4. 更新 `README.md`「更新记录」：追加 `### vX.Y.Z（YYYY-MM-DD）` 小节，摘要与详细说明一致。
5. 涉及权限、包体、签名、上架依赖变化时，同步 `docs/上架准备.md`。
6. 构建 debug 与 release，核对产物版本与包大小（`pack.info`）；对外留档按命名规范放入 `dist/`（`dist/` 已被 gitignore，不入库）。
7. 发布提交信息沿用历史格式：`docs(release): vX.Y.Z 更新说明，版本号升至 X.Y.Z`，或 `docs(release): 补充 vX.Y.Z ...`。**提交、打 tag、发布仅在用户明确要求时执行**；tag 命名为 `vX.Y.Z`，打在通过验收的提交上。
8. 发布说明（版本更新说明、README 更新记录、GitHub Release 正文）必须遵守 §6.2 文风。

### 6.2 版本说明文风：严谨、克制、专业

风格基准：DeepSeek Harness 的中文 Release Notes 写法（https://github.com/deepseek-ai/deepseek-harness/releases）。其特点是：开场一句客观定位版本，分「新增功能 / 体验优化 / 问题修复 / 升级说明」等小节，条目以动词开头直接陈述事实，写清改了什么、影响什么、如何迁移，不写修饰性形容词。只学其克制与信息密度，不照搬其格式与英文模板。

硬性要求：

- **禁止 emoji、颜文字、感叹号堆叠、网络梗、卖萌或自夸式表达**（如「重磅」「炸裂」「终于来了」「粉粉嫩嫩」）。版本说明、README「更新记录」、GitHub Release 正文、提交信息中一律不出现 emoji。README 开头的介绍性文字保持原状，但不得扩散到版本说明中。
- **事实优先**：每条写「改了什么、影响什么、如何验证 / 如何迁移」。能量化的给出数字（版本号、包大小、错误码、文件路径、设备型号、测试数量），不能量化的说清行为差异。
- **主语明确、不写空话**：写「修复了开启防截屏后应用内仍可截图的问题」，不写「优化了体验」「提升了稳定性」。没有数据支撑不下结论。
- **先定位，再展开**：开头用一句陈述句概括本版（不带感叹号）；破坏性变更、行为变更（移除功能、升级后自动清理旧设置、最低系统版本变化）必须单列成节并靠前，不得藏在列表里。
- **Bug 修复写三段**：现象 → 根因（附错误码、日志片段、涉及文件）→ 修复方式（改了哪个文件、什么机制）。
- **条目句式**：以动词开头（新增 / 修复 / 调整 / 移除 / 改善 / 替换），一条只讲一件事；标题用名词短语（如「一、Bug 修复：防截屏保护失效」）；列表项用完整陈述句，不加感叹号。
- **格式**：中英文之间加空格；代码、路径、字段、错误码用反引号；版本号首次出现写 `vX.Y.Z`；标题层级与既有版本说明保持一致。
- **如实写遗留**：未验证项、已知问题、设备 / 平台限制必须写入「已知遗留」，未真机测的写「未真机实测」，不得用模糊措辞带过。
- **不写内部过程**：不出现「AI 修改」「多轮调试」等过程叙述，只保留结论、证据与验证记录。
- 语言以中文为主，可夹带必要英文技术名词；同一篇说明内不混用中英标题体系。
- 发布说明不得包含凭据、密钥、本机绝对路径中的用户名、未公开的签名信息。

### 6.3 版本更新说明模板

沿用 `docs/版本更新说明-v1.3.0.md` / `v1.3.1.md` 的现有结构：

````markdown
# 鹿了么 vX.Y.Z 版本更新说明

> **版本号**：`X.Y.Z`（versionCode `xxxxxxx`，buildVersion `n`）
> **发布日期**：YYYY-MM-DD
> **构建产物**：filename.hap（字节数，构建模式 + 是否签名）
> **包名**：`com.luleme.app`　**SDK**：compatible/target `26.0.0`

一句话概括：本版做了什么（陈述句，不加感叹号）。

---

## 一、新增 / 修复 / 行为变更：<主题>
（Bug 修复按「现象 / 根因 / 修复」三段展开；功能与变更按行为描述）

---

## 二、工程改动
| 文件 | 改动 |
| --- | --- |

---

## 三、验证记录（真机 / 单测：设备型号 / 系统 / API）
- 逐条写明执行的命令或操作与观察到的结果

---

## 四、已知遗留
- 沿用项与新增未验证项
````

- 补丁版本可以合并部分小节，但**版本头、工程改动、验证记录、已知遗留**四部分不可省略。
- README「更新记录」只保留要点摘要（1–5 条），细节指向详细说明文档。

## 7. 安全与仓库红线

- **签名材料与密码永不入库**：开源仓库的 `build-profile.json5` 中 `signingConfigs` 必须为空数组。本地调试签名配置由 DevEco Studio 自动签名写入工作区，含 `keyPassword` / `storePassword` 等敏感字段；**提交前必须检查 `git diff build-profile.json5`**，绝不提交本地签名块。需要备份时仅保存到已被 gitignore 的 `build-profile.signed.json5` 或 `.local/`。
- 工作区中带本地签名的 `build-profile.json5` 属于用户本地状态：**不要输出、粘贴、记录其证书路径与密码**；不要使用 `git add -A` / `git add .`，逐文件暂存。
- 不提交：`build/`、`.hvigor/`、`.idea/`、`oh_modules/`、`dist/`、`.cache/`、`local.properties`、`.dsh/skills/`、`dfx_skills/`、`*.p12`、`*.p7b`、`*.cer`、`*.key`、任何密码与密钥。
- 不修改 `AppScope/app.json5` 的 `bundleName`、`vendor`；不修改已发布的持久化键名与表结构语义（兼容性契约，见命名规范 §5）。
- 备份导出 / 导入只操作本地 JSON 文件，文件名 `luleme_backup_YYYYMMDD-HHmm.json`；不新增任何对外传输通道。
- 依赖变更、权限变更、加密相关实现必须经用户确认，并如实写入版本说明与 `docs/上架准备.md`。

## 8. 文档索引

| 文档 | 内容 |
| --- | --- |
| `README.md` | 项目介绍、功能、技术要点、构建、更新记录、开源许可 |
| `CONTRIBUTING.md` | 贡献流程、Issue / PR 要求、代码规范 |
| `AGENTS.md` | 本文件，Agent 行为约束 |
| [`docs/命名与版本规范.md`](docs/命名与版本规范.md) | 项目标识、版本号公式、变量 / 文件 / 资源 / 存储键命名、日志、提交与产物命名 |
| `docs/调试与修改指南.md` | DevEco 调试、hilog、代码地图与常见修改入口（部分行号可能已过时，按关键词定位） |
| `docs/上架准备.md` | AppGallery 上架清单、隐私政策模板、发布流程 |
| `docs/版本更新说明-v1.5.0.md` 等 | 各版本详细说明、根因、工程改动、验证记录、已知遗留 |
| `docs/history.md` | v1.1.0 – v1.4.0 历史更新记录 |
| `docs/沉浸光感适配规划.md`、`docs/UI升级计划.md`、`docs/v1.2.0-功能设想与评估.md`、`docs/Bug修复记录-首页数据不刷新.md`、`docs/UI优化记录-第二轮.md` | 历史规划与记录，仅作背景参考 |
| `docs/screenshots/` | 改动前后对比截图（`before-*.png` / `after-*.png`） |
| `tools/make_icon.ps1` | 应用图标生成脚本 |

新增文档时同步更新本索引。

## 9. 交付前自查

- [ ] 未触碰隐私红线：无网络权限 / 联网代码 / 敏感日志 / 数据外发 / 签名入库
- [ ] 涉及鸿蒙 API 的不确定点已查 skill 与本机 SDK，而非凭记忆编写
- [ ] 只改了任务相关文件，未覆盖用户未提交的改动
- [ ] `logic/` 纯函数改动已补 `LocalUnit.test.ets` 用例；构建 / 单测结果按实际输出记录
- [ ] 发版时已同步 `AppScope/app.json5`、版本更新说明、README 更新记录、tag（仅在用户要求时）
- [ ] 版本说明符合 §6.2 文风（无 emoji、无空话、含验证记录与已知遗留）
- [ ] 未在未授权情况下 commit / push / 打 tag
- [ ] 回报中列出改动文件、验证结果、未验证项与遗留
