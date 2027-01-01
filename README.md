<p align="center">
  <a href="https://github.com/Lobing11/luleme-HarmonyOS/releases/download/v1.5.1/luleme-v1.5.1-release-unsigned.hap"><strong>下载 HarmonyOS 1.5.1 · HAP</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/Lobing11/luleme-HarmonyOS/releases/tag/v1.5.1">版本说明与校验值</a>
</p>
<p align="center"><sub>API 26 · 未签名，需自行签名后安装</sub></p>

<h1 align="center">🦌 鹿了么 · 林间手记</h1>
<p align="center">一款记录自慰次数与心情的本地日记。无需账号，离线可用。</p>

![首页插画 · 晨雾湖岸](entry/src/main/resources/base/media/muse.webp)

> **安装前请留意**　顶部的 HAP 是未签名安装包，不能直接点开安装。请使用自己的签名在设备上部署。验证范围见 [v1.5.1 版本说明](docs/版本更新说明-v1.5.1.md)。

## 作者的话

> **_还在为不自律而烦恼吗？_**
>
> 不妨试试最新力（da）作（fen）---- **鹿了吗**
>
> 作者忙于向 GitHub 上搬屎，更新随缘~

## 简介

本地私密健康记录 App（HarmonyOS NEXT / ArkTS）。对标「月经记录」类 App 的交互模式，用于**本地记录**个人自慰数据。

所有数据仅保存在设备本地，**应用不申请任何网络权限，不上传任何数据**。

## 从桌面记一笔

长按应用图标，进入 **服务卡片 → 林间速记**，选择 **2×2** 或 **2×4**。桌面只显示插画与入口，不显示次数或历史。

1. 点「记一下」打开应用。启用了应用锁时，请在一分钟内解锁。
2. 保存后，首页按钮会短暂变成「已保存 · 撤销」，误触后 **5 秒内** 可以撤销。
3. 需要补充心情、备注或网站时，使用首页「详细记录」。速记不会替你选择心情。

## 鹿过的时光

<img align="right" src="entry/src/main/resources/base/media/starlake.webp" width="23%" alt="年度报告背景插画 · 星夜湖畔">

从 **统计 → 鹿过的时光** 进入年度报告，选择年份，左右滑动读完 11 章。

- **相遇与足迹**　看看这一年的第一条记录，以及有记录的日子。
- **昼夜、一周与四季**　按小时、星期和月份查看分布，回顾最长间隔与常见心情。
- **时间印记**　最早与最晚按本地钟点比较。单日最高显示并列天数，最短间隔列出前后两个完整时刻，跨午夜也按实际时长计算。
- **尾声**　把年度称号保存成 PNG 纪念图。默认隐藏次数和天数，可在保存前打开显示开关。

<br clear="all">

## 日常功能

| 入口         | 功能                                                                                                                                                                     |
|:------------ |:------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| 首页与月历   | 一键记录、详细记录（日期 / 时间 / 心情 5 档 / 备注 / 网站）、补记，按日期查看与编辑；日历热力图按当日次数着色（5 档深浅）。                                              |
| 统计         | 区间次数、活跃天数、日均次数、最长连续、平均间隔与上期对比，支持近 7 天 / 近 30 天 / 本月 / 近 3 个月 / 近 6 个月 / 今年 / 全部 / 自定义日期；另有时间印记、趋势与分布。 |
| 年度报告     | 从「统计 → 鹿过的时光」进入，跟随 11 章回顾全年，可保存 PNG 纪念图。                                                                                                     |
| 网站回访     | 手动填写 HTTPS 网址，只保存网站来源。回访交给系统浏览器，30 分钟内的下一次速记可关联该站点。                                                                   |
| 应用锁与隐私 | 4–6 位 PIN（随机盐 + SHA-256 哈希存储）、生物识别解锁（设备支持时）、退到后台自动重锁、防截屏保护、每日定时提醒。                                                        |
| 备份         | 导出 / 导入 JSON 备份、清空全部记录。                                                                                                                                    |
| 外观         | 浅色 / 深色自动适配，粉色系界面（**当机长也要粉粉嫩嫩(๑•ᴗ•๑)**）；支持沉浸光感材质档位（自适应 / 精致 / 均衡 / 柔和）。                                                  |

记录留在本机，应用不读取浏览历史或 Cookie。**JSON 备份为明文，包含关联域名。导入会替换当前数据**，建议先导出一份备份。

## 界面截图

以下截图取自 v1.5.1 真机（MRT-AL10 / HarmonyOS 26 / API 26）的浅色模式，应用跟随系统自动适配浅色与深色。

<p align="center">
  <a href="docs/screenshots/v1.5.1-home.jpg"><img src="docs/screenshots/v1.5.1-home.jpg" width="31%" alt="首页：今日记录、月历与一键记录"></a>
  <a href="docs/screenshots/v1.5.1-stats.jpg"><img src="docs/screenshots/v1.5.1-stats.jpg" width="31%" alt="统计：鹿过的时光、统计范围与指标"></a>
  <a href="docs/screenshots/v1.5.1-yearbook.jpg"><img src="docs/screenshots/v1.5.1-yearbook.jpg" width="31%" alt="年度报告：序章"></a>
</p>
<p align="center"><sub>首页　·　统计　·　年度报告</sub></p>

<p align="center">
  <a href="docs/screenshots/v1.5.1-stats-long.jpg"><img src="docs/screenshots/v1.5.1-stats-long.jpg" width="34%" alt="统计页长截图：鹿过的时光、统计范围、时间印记、区间趋势与分布"></a>
</p>
<p align="center"><sub>统计页长截图　·　统计范围、时间印记、区间趋势与分布</sub></p>

<details>
<summary>更多截图 · 设置、关于与年度纪念图</summary>

<p align="center">
  <a href="docs/screenshots/v1.5.1-settings.jpg"><img src="docs/screenshots/v1.5.1-settings.jpg" width="31%" alt="设置：隐私与安全、沉浸光感、提醒与数据"></a>
  <a href="docs/screenshots/v1.5.1-about.jpg"><img src="docs/screenshots/v1.5.1-about.jpg" width="31%" alt="关于：版本 1.5.1 与隐私说明"></a>
  <a href="docs/screenshots/v1.5.1-yearbook-ending.jpg"><img src="docs/screenshots/v1.5.1-yearbook-ending.jpg" width="31%" alt="年度报告尾声与纪念图保存"></a>
</p>
<p align="center"><sub>设置　·　关于　·　年度纪念图</sub></p>

</details>

<details>
<summary><strong>技术要点与目录结构</strong></summary>

| 项目      | 方案                                                                                                      |
| --------- | --------------------------------------------------------------------------------------------------------- |
| 语言 / UI | ArkTS + ArkUI 声明式（Stage 模型）                                                                        |
| 本地存储  | RelationalStore（SQLite，`records` 表）+ Preferences（`luleme_settings`）                                 |
| 路由      | Navigation + NavPathStack（NavDestination）                                                               |
| 安全      | `@kit.CryptoArchitectureKit`（SHA-256）、`@kit.UserAuthenticationKit`（生物识别）、窗口隐私模式（防截屏） |
| 提醒      | `@kit.BackgroundTasksKit`（`reminderAgentManager`）                                                       |
| 文件      | `@kit.CoreFileKit`（DocumentViewPicker 备份导出 / 导入、纪念图保存）                                      |
| 桌面卡片  | `@kit.FormKit`（服务卡片 `QuickCard` / `QuickFormAbility`）                                               |
| 测试      | hypium 单元测试（`entry/src/test`）与 Node 测试脚本（`tools/report.test.mjs`）                            |

```text
entry/src/main/ets/
├── entryability/       Ability 入口（初始化数据层、后台置锁、隐私模式）
├── entrybackupability/ 系统备份扩展 Ability
├── formability/        桌面速记卡片扩展 Ability（QuickFormAbility）
├── widget/             桌面速记服务卡片 UI（QuickCard）
├── common/             常量、设计 token、材质与窗口 / 安全区工具
├── model/              数据模型与备份校验（RecordModel）
├── data/               RecordRepository（RDB）、SettingsStore（Preferences）
├── logic/              纯函数与系统能力封装（统计、日历、安全、提醒、年报）
├── components/         CalendarHeatmap、TrendChart、StatTile、EmptyState、NavIconButton
└── pages/              Index、RecordEdit、Stats、Settings、Lock、YearBook
```

</details>

<details>
<summary><strong>开发、构建与测试</strong></summary>

- 主工程使用 ArkTS 和 ArkUI，`compatibleSdkVersion` 与 `targetSdkVersion` 统一为 API 26（HarmonyOS 26.0.0）。在 DevEco Studio 26.x 中打开仓库，配置自己的调试签名后部署到真机或模拟器。
- 命令行构建使用 DevEco Studio 自带的 hvigor（工程未提交 wrapper；以下以 `D:\DevEco Studio` 为例，按实际安装路径调整）：

```bat
set DEVECO_SDK_HOME=D:\DevEco Studio\sdk
set NODE_HOME=D:\DevEco Studio\tools\node
"D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat" --mode module -p product=default -p module=entry@default -p buildMode=debug assembleHap --no-daemon
```

- 使用 Node.js 24 或更新版本运行 `node tools/report.test.mjs`，验证年报统计与网站来源处理；完整逻辑单测位于 `entry/src/test/LocalUnit.test.ets`，可运行：

```bat
"D:\DevEco Studio\tools\hvigor\bin\hvigorw.bat" --mode module -p product=default -p module=entry@default test --no-daemon
```

[桌面卡片](entry/src/main/ets/widget/QuickCard.ets) · [年报页面](entry/src/main/ets/pages/YearBook.ets) · [历史版本记录](docs/history.md) · [贡献指南](CONTRIBUTING.md)

</details>

## 隐私与合规

- 全程无网络权限：`entry/src/main/module.json5` 未声明 `ohos.permission.INTERNET`，应用不发起任何网络请求，也不集成上传、统计或崩溃上报 SDK。
- 仅声明 3 项权限：`ohos.permission.ACCESS_BIOMETRIC`、`ohos.permission.PUBLISH_AGENT_REMINDER`、`ohos.permission.PRIVACY_WINDOW`。
- 所有记录仅保存在本机：`luleme.db` 的 `records` 表（RelationalStore）与 `luleme_settings`（Preferences）；PIN 仅保存随机盐与 SHA-256 哈希。
- 备份导出 / 导入只操作本地 JSON 文件（`luleme_backup_YYYYMMDD-HHmm.json`），不新增任何对外传输通道。
- 上架材料清单见 [`docs/上架准备.md`](docs/上架准备.md)。

## 更新记录

### v1.5.1（2027-01-01）

- 底部导航：选中胶囊改为横向全圆胶囊，支持左右拖动、跟手吸附与拖动光感；点击、内容横滑与速记卡片切页时胶囊位置保持同步
- 修复左右翻页跳变：移除 HdsTabs 的 `index` 绑定与 `onSelected` 回写，切页动画不再被打断；回到日历时延后到动画结束再刷新数据
- 首页：移除「打开上次网站 · 30 分钟内速记关联 / 取消下次关联」快捷入口，日详情「回访」与 30 分钟关联逻辑保留
- 设置页：精简说明小字，新增 `color_section_title` 提升浅色分组标题对比度，版本徽标改为中性灰
- 版本号 1.5.0 → 1.5.1

详细说明见 [`docs/版本更新说明-v1.5.1.md`](docs/版本更新说明-v1.5.1.md)。

### v1.5.0（2026-12-31）

- 新增桌面速记服务卡片、十一章年度报告与年度纪念图 PNG 导出
- 新增关联网站来源、系统浏览器回访与 30 分钟内速记关联（进程被回收后可恢复待关联状态）
- 数据层新增 `site` 字段与幂等迁移，备份导入改为事务替换并校验记录与版本
- 修复空备份无法导入、非整数心情与异常备份条目校验不严的问题，补充本地单测
- 版本号 1.4.0 → 1.5.0；统一 API 26 构建，移除 API 24 兼容脚本与外部 Fork 下载入口

详细说明见 [`docs/版本更新说明-v1.5.0.md`](docs/版本更新说明-v1.5.0.md)。更早版本见 [`docs/history.md`](docs/history.md)。

## 贡献与许可

欢迎任何形式的贡献：Bug 报告、功能建议、代码与文档。提交 Issue 或 PR 前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)；首次贡献者可先找标有 `good first issue` 的 Issue；贡献者名单会自动展示在仓库右侧 Contributors 区域。

本项目基于 [MIT License](LICENSE) 开源。开源版已剥离本地签名配置（`build-profile.json5` 的 `signingConfigs` 为空）；本地调试请在 DevEco Studio 中配置自己的签名。

> 本项目为个人健康记录工具，所有数据仅保存在用户设备本地。请在转载、宣传时保持内容健康化，并自行确认应用名称与第三方商标的兼容性。

---

1.5.0 的桌面卡片、年度报告、纪念图与网站来源基础实现来自贡献者 [Lsj0190](https://github.com/Lsj0190) 的 PR #5。晨雾湖岸与星夜湖畔插画由 [Muse](https://muse.ai/) 辅助创作。代码采用 [MIT 许可](LICENSE)。
