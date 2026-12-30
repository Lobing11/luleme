<p align="center">
  <a href="https://github.com/Lsj0190/luleme/releases/download/v1.6.0/luleme-HarmonyOS-1.6.0-API24-unsigned.hap"><strong>⬇ 下载 HarmonyOS 1.6.0 · HAP</strong></a>
  &nbsp; · &nbsp; <a href="https://github.com/Lsj0190/luleme/releases/tag/v1.6.0">版本说明与校验值</a>
  &nbsp; · &nbsp; <a href="https://github.com/Lsj0190/luleme_Android">Android 版</a>
</p>
<p align="center"><sub>API 24 兼容构建 · 未签名，需自行签名后安装</sub></p>

<h1 align="center">鹿了么 · 林间手记</h1>
<p align="center">一款记录自慰次数与心情的本地日记。无需账号，离线可用。</p>

![首页插画 · 晨雾湖岸](entry/src/main/resources/base/media/muse.webp)

> **安装前请留意**　顶部的 HAP 是未签名预发布包，不能直接点开安装。请使用自己的签名在设备上部署。API 24 兼容构建已通过，尚未完成真机验证。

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

| 入口 | 功能 |
| :--- | :--- |
| 首页与月历 | 一键记录、补记、按日期查看与编辑。 |
| 统计 | 查看次数、活跃天数、日均次数及上期对比，支持预设范围和自定义日期。 |
| 网站回访 | 手动填写 HTTPS 网址，只保存网站来源。回访交给系统浏览器，30 分钟内的下一次速记可关联该站点，也可取消。 |
| 设置 | PIN、生物识别、防截屏、定时提醒和 JSON 备份。 |

记录留在本机，应用不读取浏览历史或 Cookie。**JSON 备份为明文，包含关联域名。导入会替换当前数据**，建议先导出一份备份。

## 鸿蒙界面截图

下图来自上游旧版，展示月历、统计和设置的操作入口。1.6 版首页和年报采用上方的晨雾与星夜插画。

<p align="center">
  <a href="docs/screenshots/after-calendar.png"><img src="docs/screenshots/after-calendar.png" width="31%" alt="月历"></a>
  <a href="docs/screenshots/after-stats.png"><img src="docs/screenshots/after-stats.png" width="31%" alt="统计"></a>
  <a href="docs/screenshots/after-settings.png"><img src="docs/screenshots/after-settings.png" width="31%" alt="设置"></a>
</p>
<p align="center"><sub>月历　 · 　统计　 · 　设置</sub></p>

<details>
<summary>查看更多旧版截图 · 单日详情与应用锁</summary>

<p align="center">
  <img src="docs/screenshots/after-daysheet.png" width="39%" alt="单日记录详情">
  <img src="docs/screenshots/after-pin-panel.png" width="39%" alt="设置应用锁">
</p>

</details>

<details>
<summary><strong>开发、签名与测试</strong></summary>

- 主工程使用 ArkTS 和 ArkUI，保留 API 26 配置。在 DevEco Studio 中打开仓库，配置自己的调试签名后部署。
- 要复现本次的 API 24 兼容包，请在**单独的构建副本**中将 `build-profile.json5` 的两处 `26.0.0` 改成 `6.1.1(24)`，运行 `python tools/compat24.py`，然后构建 HAP。脚本会把 API 26 专属材质替换成普通颜色与模糊效果。
- 使用 Node.js 24 或更新版本运行 `node tools/report.test.mjs`，验证年报统计与网站来源处理。

[桌面卡片](entry/src/main/ets/widget/QuickCard.ets) · [年报页面](entry/src/main/ets/pages/YearBook.ets) · [上游更新记录](docs/history.md) · [贡献指南](CONTRIBUTING.md)

</details>

---

基于 [Lobing11/luleme](https://github.com/Lobing11/luleme) 维护。晨雾湖岸与星夜湖畔插画由 [Muse](https://muse.ai/) 辅助创作。代码采用 [MIT 许可](LICENSE)。
