<div align="center">

# ⚡ SugarWatt

[English](README.md) | 简体中文 · [官网](https://leizikang.github.io/SugarWatt/zh/) · [更新日志](CHANGELOG.md)

**独立、非官方、MITNC-1.1 免费公开源码的 Apple 全平台原生工具（兼容支持公开 MCP 接口的制糖工厂 CoCan / 小电拼系列桌面充电器）。**

[![Platforms](https://img.shields.io/badge/Platforms-macOS%2014+%20%7C%20iOS%2017+%20%7C%20watchOS%2010+-111111?style=flat-square&logo=apple)](ARCHITECTURE.md)
[![Swift](https://img.shields.io/badge/Swift-6%20%7C%205.9%2B-F05138?style=flat-square&logo=swift&logoColor=white)](Packages/KangChargeCore/Package.swift)
[![License](https://img.shields.io/badge/License-MITNC--1.1-red?style=flat-square)](LICENSE)
[![Zero Backend](https://img.shields.io/badge/Backend-Zero%20Relay%20%C2%B7%20Local%20Only-2563EB?style=flat-square)](ARCHITECTURE.md)

<a href="https://apps.apple.com/app/sugarwatt/id6838418277"><img src="https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/zh-cn" alt="在 App Store 下载" height="48" /></a>

<sub>Mac、iPhone 与 Apple Watch · 统一免费下载</sub>

[macOS 客户端](Apps/macOS) · [iOS 与 watchOS 客户端](Apps/iOS) · [共享核心包 (`KangChargeCore`)](Packages/KangChargeCore) · [架构说明](ARCHITECTURE.md) · [电量等价物 JSON](https://github.com/LeiZiKang/sugarwatt-equivalents)

</div>

---

SugarWatt 是独立、MITNC-1.1 协议的 SwiftUI 全平台套件，通过制糖工厂官方 `ionbridge-mcp` 接口与你的小电拼**直接通信**——零自建中继服务器、零账号体系、零固件改动、零第三方统计。

<p align="center">
  <img src="docs/screenshots/macos-live-hero.png" alt="SugarWatt macOS 实时充电总览" width="90%" />
</p>

## 界面一览

### macOS · 浅色模式、菜单栏与桌面小组件

| 浅色主界面 | 菜单栏面板 |
| :---: | :---: |
| <img src="Apps/macOS/docs/screenshots/dashboard-light.png" alt="macOS 浅色模式" width="100%" /> | <img src="Apps/macOS/docs/screenshots/menubar-light.png" alt="macOS 菜单栏" width="100%" /> |

| 大号交互功率小组件 | 每日用电热力图小组件 |
| :---: | :---: |
| <img src="Apps/macOS/docs/screenshots/widget-large-light.png" alt="大号功率小组件" width="100%" /> | <img src="Apps/macOS/docs/screenshots/widget-heatmap-medium-light.png" alt="每日用电热力图小组件" width="100%" /> |

### iPhone 与 Apple Watch · 自由画板、横屏常亮副屏与手表伴侣

| iPhone 实时看板 | 每日用电分析 | Apple Watch 伴侣 |
| :---: | :---: | :---: |
| <img src="docs/screenshots/ios-portrait-light.png" alt="iOS 竖屏看板" width="230" /> | <img src="docs/screenshots/ios-daily-energy.png" alt="iOS 每日用电分析" width="230" /> | <img src="docs/screenshots/watch-overview.png" alt="watchOS 伴侣" width="170" /> |

<p align="center">
  <img src="docs/screenshots/ios-landscape-desk.png" alt="iPhone 横屏 StandBy 常亮桌搭副屏" width="76%" />
</p>

---

## 仓库结构

| 目录 / 仓库 | 平台 / 职责 | 核心能力 |
| --- | --- | --- |
| [**`Apps/macOS/`**](Apps/macOS) | macOS 14+ 客户端与桌面小组件 | 程序坞与菜单栏驻留、本机实时功率、悬浮功率胶囊、实时负载曲线、安全单口开关、快捷指令与桌面 WidgetKit |
| [**`Apps/iOS/`**](Apps/iOS) | iOS 17+ 客户端与小组件 | Liquid Glass 标签页、自由 `1×1` / `2×1` 组件画板、横屏 StandBy 常亮副屏、锁屏实时活动与灵动岛 |
| [**`Apps/watchOS/`**](Apps/watchOS) | watchOS 10+ 独立应用与表盘组件 | 数码表冠三页监控、表冠切模式卡片与表盘复杂功能 |
| [**`Apps/Shared/Mobile/`**](Apps/Shared/Mobile) | iOS + watchOS 共享资源 | 多语言词条目录与隐私清单 |
| [**`SugarWatt.xcodeproj`**](SugarWatt.xcodeproj) | 单一 Xcode 工程 | 6 个 Target（Xcode 16+ 蓝色同步文件夹），Scheme：`KangCharge`、`KangChargeiOS`、`KangChargeWatch` |
| [**`Packages/KangChargeCore/`**](Packages/KangChargeCore) | 共享 Swift Package | HTTP+SSE `ionbridge-mcp` 客户端、USB-PD 模型、`EnergyLedger`、离线演示模拟器、共享 SwiftUI 组件与单元测试 |
| [**`ARCHITECTURE.md`**](ARCHITECTURE.md) | 系统架构说明 | 端到端 Mermaid 架构图、数据流、钥匙串与 iCloud KVS 同步模型 |
| [**`sugarwatt-equivalents`**](https://github.com/LeiZiKang/sugarwatt-equivalents) | 社区 JSON 换算库 | 将 `kWh` 换算为日常趣味对比（iPhone 满充、意式浓缩、电车续航等），带内置离线兜底 |

---

## 工作原理

```mermaid
flowchart TB
    MCP["制糖工厂小电拼<br/>官方 ionbridge-mcp (HTTP + SSE)"] <-->|"设备直连 HTTPS/SSE<br/>(访问令牌仅留本机)"| CORE["Packages/KangChargeCore<br/>(KangChargeCore + KangChargeUI + KangChargeWidgetUI)"]
    EQ["只读静态 JSON<br/>sugarwatt-equivalents"] -.->|"可选 GET + 离线兜底"| CORE
    CORE --> MAC["Apps/macOS<br/>macOS 14+ · 菜单栏 · 桌面小组件"]
    CORE --> IOS["Apps/iOS + Apps/watchOS<br/>iOS 17+ · watchOS 10+ · 横屏副屏 · 小组件"]
    MAC <--> SYNC["系统 Keychain · iCloud 钥匙串 · iCloud KVS"]
    IOS <--> SYNC
```

- **零中继后端**：粘贴一次 MCP 地址，三端统一安全存入系统 **Keychain**（开启 iCloud 同步时通过端到端加密的 iCloud 钥匙串在个人设备间自动同步），直接与充电器通信。
- **本机实时功率与离线演示模式**：Mac 版无需连接桌面充电器即可查看本机功耗与供电；没有设备时也可一键开启**演示模式**完整体验全部界面。
- **单工程与共享核心包**：[`Apps/macOS`](Apps/macOS)、[`Apps/iOS`](Apps/iOS) 与 [`Apps/watchOS`](Apps/watchOS) 同属单一 `SugarWatt.xcodeproj` 并共用 [`Packages/KangChargeCore`](Packages/KangChargeCore)。

---

## 从源码构建

**环境要求：** macOS 14+ 与 Xcode 16+。

```bash
git clone https://github.com/LeiZiKang/SugarWatt.git
cd SugarWatt

# 1. 运行共享 Swift Package 单元测试
swift test --package-path Packages/KangChargeCore

# 2. 配置签名后打开工程
cp Config/Local.xcconfig.example Config/Local.xcconfig
open SugarWatt.xcodeproj
```

> 真机运行前请在 `Config/Local.xcconfig` 中填写你的 Apple Developer `DEVELOPMENT_TEAM` 与 `BUNDLE_ID_PREFIX`。

---

## 隐私与免责声明

- **独立、非官方、非商业开源项目**：由作者基于 MITNC-1.1 协议独立原创编写，100% 免费、无广告、无内购、无商业变现，与制糖工厂（CANDYSIGN）无任何隶属、背书或赞助关系。文中提及的第三方产品名称与商标均归各自权利人所有，仅用于指示性、描述性的兼容性说明。
- **仅连公开接口、零逆向工程**：仅通过用户自行开启并手工粘贴的公开 MCP（`/sse`）地址直连你自己的设备；不包含任何逆向工程、不绕过任何鉴权或安全保护、不刷写固件，亦不包含任何厂商专有代码、SDK 或美术素材。
- **无统计、无广告、无自建服务器**：你的 MCP 地址仅存于 Apple 系统 Keychain（并在开启 iCloud 同步时通过端到端加密的 iCloud 钥匙串同步至你自己的设备），除直连你的充电器外绝不上传；每日用电历史与上次选择的充电模式仅保存在本机及你私人的 Apple iCloud 键值存储中。
- **硬件安全与按现状提供**：端口开关及充电/温控模式调节会作用于真实硬件，相关风险由用户自行承担。本软件按「现状」提供，详见 [MITNC-1.1 协议](LICENSE)、[使用条款](https://leizikang.github.io/SugarWatt/zh/terms/) 与 [隐私政策](https://leizikang.github.io/SugarWatt/zh/privacy/)。
- **善意联系与配合调整**：如相关商标权利人或服务提供方认为任何具体措辞或兼容性表述可能造成来源混淆，请通过 [GitHub Issues](https://github.com/LeiZiKang/SugarWatt/issues) 联系，作者将本着善意原则及时核实并调整。

## 开源协议

基于 [MIT + No Capture (`MITNC-1.1`)](LICENSE) 协议发布。
