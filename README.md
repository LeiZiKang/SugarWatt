<div align="center">

# ⚡ SugarWatt

English | [简体中文](README.zh-CN.md) · [Website](https://leizikang.github.io/SugarWatt/) · [Changelog](CHANGELOG.md)

**An independent, unofficial, MITNC-1.1 source-available Apple-native companion compatible with CANDYSIGN (制糖工厂) CoCan smart desk chargers via their public MCP interface.**

[![Platforms](https://img.shields.io/badge/Platforms-macOS%2014+%20%7C%20iOS%2017+%20%7C%20watchOS%2010+-111111?style=flat-square&logo=apple)](ARCHITECTURE.md)
[![Swift](https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat-square&logo=swift&logoColor=white)](Packages/KangChargeCore/Package.swift)
[![License](https://img.shields.io/badge/License-MITNC--1.1-red?style=flat-square)](LICENSE)
[![Zero Backend](https://img.shields.io/badge/Backend-Zero%20Relay%20%C2%B7%20Local%20Only-2563EB?style=flat-square)](ARCHITECTURE.md)

<a href="https://apps.apple.com/app/sugarwatt/id6838418277"><img src="https://toolbox.marketingtools.apple.com/api/v2/badges/download-on-the-app-store/black/en-us" alt="Download on the App Store" height="48" /></a>

<sub>iPhone, Apple Watch &amp; Mac · One universal free download</sub>

[macOS App](Apps/macOS) · [iOS & watchOS App](Apps/iOS) · [Shared SPM (`KangChargeCore`)](Packages/KangChargeCore) · [Architecture](ARCHITECTURE.md) · [Energy Equivalents JSON](https://github.com/LeiZiKang/sugarwatt-equivalents)

</div>

---

SugarWatt is an independent, MITNC-1.1 source-available SwiftUI suite that talks **directly** to your CANDYSIGN smart desk charger over its official `ionbridge-mcp` endpoint — no custom relay server, no user accounts, no firmware flashing, and no third-party analytics.

<p align="center">
  <img src="docs/screenshots/macos-live-hero.png" alt="SugarWatt for macOS — Live Charging Overview" width="90%" />
</p>

## Visual Tour

### macOS · Light Mode, Menu Bar & Desktop Widgets

| Light Mode Dashboard | Menu Bar Presence |
| :---: | :---: |
| <img src="Apps/macOS/docs/screenshots/dashboard-light.png" alt="macOS Light Mode" width="100%" /> | <img src="Apps/macOS/docs/screenshots/menubar-light.png" alt="macOS Menu Bar" width="100%" /> |

| Large Interactive Power Widget | Daily Energy Heatmap Widget |
| :---: | :---: |
| <img src="Apps/macOS/docs/screenshots/widget-large-light.png" alt="Large Power Widget" width="100%" /> | <img src="Apps/macOS/docs/screenshots/widget-heatmap-medium-light.png" alt="Daily Energy Heatmap Widget" width="100%" /> |

### iPhone & Apple Watch · Modular Board, StandBy Desk & Watch Companion

| iPhone Live Dashboard | Daily Energy Analytics | Apple Watch Companion |
| :---: | :---: | :---: |
| <img src="docs/screenshots/ios-portrait-light.png" alt="iOS Portrait Dashboard" width="230" /> | <img src="docs/screenshots/ios-daily-energy.png" alt="iOS Daily Energy Analytics" width="230" /> | <img src="docs/screenshots/watch-overview.png" alt="watchOS Companion" width="170" /> |

<p align="center">
  <img src="docs/screenshots/ios-landscape-desk.png" alt="iOS StandBy-Style Landscape Desk Dashboard" width="76%" />
</p>

---

## Inside This Monorepo

Click any directory below to jump straight into its source code and documentation:

| Directory / Repo | Platform / Role | Highlights |
| --- | --- | --- |
| [**`Apps/macOS/`**](Apps/macOS) | macOS 14+ App & Desktop Widgets | Menu bar & Dock presence, pure SwiftUI Canvas live load curve, safe per-port switches, Shortcuts App Intents, Desktop WidgetKit suite |
| [**`Apps/iOS/`**](Apps/iOS) | iOS 17+ App & Widgets | Modular `1×1` / `2×1` Widget Board, StandBy-style Landscape Desk Dashboard, Home/Lock Screen widgets |
| [**`Apps/watchOS/`**](Apps/watchOS) | watchOS 10+ App & Complications | 3-page Digital Crown Watch app and watch face complications |
| [**`Apps/Shared/Mobile/`**](Apps/Shared/Mobile) | iOS + watchOS shared resources | String Catalog and privacy manifest |
| [**`SugarWatt.xcodeproj`**](SugarWatt.xcodeproj) | Single Xcode project | 6 targets with Xcode 16 synchronized folders, schemes `KangCharge` (macOS), `KangChargeiOS` (iOS + Watch), `KangChargeWatch` |
| [**`Packages/KangChargeCore/`**](Packages/KangChargeCore) | Shared Swift Package (`KangChargeCore` + `KangChargeUI` + `KangChargeWidgetUI`) | HTTP+SSE `ionbridge-mcp` client, typed USB-PD models, `EnergyLedger`, offline Demo simulator, shared SwiftUI components, cross-platform widget board, WidgetKit views & unit tests |
| [**`ARCHITECTURE.md`**](ARCHITECTURE.md) | System Architecture & How It Works | End-to-end Mermaid diagram, data-flow walkthrough, App Group & optional iCloud KVS sync model |
| [**`sugarwatt-equivalents`**](https://github.com/LeiZiKang/sugarwatt-equivalents) | Community JSON Catalog (Public PRs) | Read-only `equivalents.json` turning raw `kWh` into intuitive comparisons (iPhone charges, espresso cups, EV km) with bundled offline fallback |

---

## Architecture & How It Works

```mermaid
flowchart TB
    MCP["CANDYSIGN Charger<br/>Official ionbridge-mcp (HTTP + SSE)"] <-->|"Direct HTTPS/SSE<br/>(token stays on device)"| CORE["Packages/KangChargeCore<br/>(KangChargeCore + KangChargeUI + KangChargeWidgetUI)"]
    EQ["Read-Only Static JSON<br/>sugarwatt-equivalents"] -.->|"Optional GET + offline fallback"| CORE
    CORE --> MAC["Apps/macOS<br/>macOS 14+ · Menu Bar · Widgets"]
    CORE --> IOS["Apps/iOS + Apps/watchOS<br/>iOS 17+ · watchOS 10+ · StandBy Desk · Widgets"]
    MAC <--> SYNC["Apple Keychain · App Groups · Optional Private iCloud KVS"]
    IOS <--> SYNC
```

- **Zero relay backend**: Paste your charger's MCP URL once; SugarWatt keeps it in Apple's system Keychain on Mac, iPhone, and Apple Watch (with optional end-to-end encrypted iCloud Keychain sync) and polls your device directly over HTTP+SSE.
- **This Mac Power & instant offline Demo Mode**: Track live Mac system draw and incoming adapter wattage right in Overview or the menu bar capsule — even before connecting a desk charger — or toggle **Demo Mode** to explore realistic multi-port wattage, charts, and widgets completely offline.
- **One project, one local Swift Package**: [`Apps/macOS`](Apps/macOS), [`Apps/iOS`](Apps/iOS) and [`Apps/watchOS`](Apps/watchOS) are all targets of a single `SugarWatt.xcodeproj` (Xcode 16 synchronized folders: new files are picked up automatically) and depend on [`Packages/KangChargeCore`](Packages/KangChargeCore) via relative path. Edit shared code once and every platform updates.

Read the full walkthrough in **[ARCHITECTURE.md](ARCHITECTURE.md)**.

---

## Build from Source

**Requirements:** macOS 14+ and Xcode 16+.

```bash
git clone https://github.com/LeiZiKang/SugarWatt.git
cd SugarWatt

# 1. Run shared Swift Package unit tests
swift test --package-path Packages/KangChargeCore

# 2. Configure signing, then open the single project
cp Config/Local.xcconfig.example Config/Local.xcconfig
open SugarWatt.xcodeproj
```

Schemes: `KangCharge` (macOS app + desktop widgets), `KangChargeiOS` (iOS app + widget + embedded Apple Watch app), `KangChargeWatch` (watch app only). Xcode Cloud setup: [docs/XCODE_CLOUD.md](docs/XCODE_CLOUD.md).

> Fill in your Apple Developer `DEVELOPMENT_TEAM` (a free personal team works) and `BUNDLE_ID_PREFIX` inside `Config/Local.xcconfig` before running on physical hardware.

---

## Privacy & Disclaimer

- **Independent, unofficial, non-commercial MITNC-1.1 source-available software**: Written independently from scratch with zero ads, paywalls, or monetization. SugarWatt is **not** affiliated with, endorsed by, or sponsored by CANDYSIGN (制糖工厂). All third-party product names and trademarks belong to their respective owners and are used solely as nominative compatibility references.
- **Public MCP only & zero reverse engineering**: Connects strictly to the user's own charger via the public, user-enabled MCP (`/sse`) URL pasted by the user. Performs zero reverse engineering, bypasses no security controls, flashes no firmware, and bundles zero proprietary vendor code, SDKs, or visual assets.
- **No telemetry, no ads, no custom servers**: Your MCP URL stays in Apple's system Keychain (and optionally syncs end-to-end encrypted via your private Apple iCloud Keychain) and talks directly to your charger. Daily energy history stays in your local App Group and optionally syncs only through your private Apple iCloud Key-Value Store.
- **Hardware safety & as-is warranty**: Port toggles and mode/thermal controls act on physical hardware at your own risk. Provided "as is" under the [MITNC-1.1 License](LICENSE), [Terms of Use](https://leizikang.github.io/SugarWatt/terms/), and [Privacy Policy](https://leizikang.github.io/SugarWatt/privacy/).
- **Good-faith notice**: If a trademark owner or hardware provider believes any specific wording or compatibility reference could cause source confusion, please open an issue on [GitHub Issues](https://github.com/LeiZiKang/SugarWatt/issues) and we will review and adjust it in good faith.

## License

Licensed under [MIT + No Capture (`MITNC-1.1`)](LICENSE).
