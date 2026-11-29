# SugarWatt Architecture & How It Works

SugarWatt is a unified Apple-native monorepo: one shared local Swift Package (`Packages/KangChargeCore`) and one XcodeGen-generated `SugarWatt.xcodeproj` (from the root `project.yml`) that builds the macOS, iOS and watchOS apps.

```
app/
├── project.yml → SugarWatt.xcodeproj   # 6 targets, schemes KangCharge / KangChargeiOS / KangChargeWatch
├── Config/                             # Base.xcconfig + git-ignored Local.xcconfig
├── ci_scripts/ci_post_clone.sh         # shared Xcode Cloud hook
├── Packages/KangChargeCore/            # KangChargeCore · KangChargeUI · KangChargeWidgetUI
└── Apps/
    ├── macOS/   App/ · Widget/ · Shared/
    ├── iOS/     App/ · Widget/
    ├── watchOS/ App/ · Widget/
    └── Shared/Mobile/                  # iOS + watchOS String Catalog & privacy manifest
```

---

## 1. Architecture Diagram

```mermaid
flowchart TB
    subgraph HW["Hardware & Read-Only Data Sources"]
        MCP["CANDYSIGN Charger<br/>Official ionbridge-mcp (HTTP + SSE)"]
        EQ["Read-Only Static JSON<br/>equivalents.json (with offline fallback)"]
    end

    subgraph SPM["Packages/KangChargeCore (Local Swift Package)"]
        direction LR
        CORE["KangChargeCore<br/>• MCP Client (HTTP + SSE)<br/>• Typed Power & USB-PD Models<br/>• EnergyLedger & Demo Simulator<br/>• Keychain & App Group Storage"]
        UI["KangChargeUI<br/>• Design Tokens (KCStyle)<br/>• Hardware UI Atoms & Charts<br/>• Widget Board (KCWidgetRegistry, KCBentoBoard, KCDock)<br/>• Calendar Heatmap & Donut"]
        WUI["KangChargeWidgetUI<br/>• Shared WidgetKit views<br/>• KCWidgetSurface & Entry"]
        UI --> CORE
        WUI --> UI
    end

    subgraph APPS["Apps/ · SugarWatt.xcodeproj (Native Apple Targets)"]
        MAC["Apps/macOS (macOS 14+)<br/>• Menu Bar & Main Dashboard<br/>• Desktop WidgetKit Suite<br/>• Shortcuts App Intents"]
        IOS["Apps/iOS (iOS 17+)<br/>• Modular Widget Board & StandBy Desk<br/>• Home & Lock Screen Widgets"]
        WATCH["Apps/watchOS (watchOS 10+)<br/>• Apple Watch App & Complications"]
    end

    subgraph SYNC["Private Local & Apple Sync"]
        KC["Apple Keychain<br/>(Device MCP URL / Token)"]
        AG["App Groups<br/>(App ↔ WidgetKit Snapshots)"]
        IC["Private iCloud KVS (Optional)<br/>(Daily Energy History Sync)"]
    end

    MCP <-->|"Direct HTTPS/SSE<br/>(No custom relay)"| CORE
    EQ -.->|"Optional GET JSON<br/>(Fallback: bundled copy)"| CORE

    CORE --> MAC
    UI --> MAC
    CORE --> IOS
    UI --> IOS
    WUI --> MAC
    WUI --> IOS
    CORE --> WATCH
    UI --> WATCH

    MAC <--> KC
    IOS <--> KC
    MAC <--> AG
    IOS <--> AG
    MAC <--> IC
    IOS <--> IC
```

---

## 2. How It Works (运行原理)

### 2.1 Direct Charger Communication (Zero Custom Backend)
1. **Local Keychain Storage**: Pasting your charger's MCP URL (or full prompt text copied from the CANDYSIGN app) extracts the `/sse` endpoint and stores it strictly locally in the **Apple Keychain**. There are no user accounts and no third-party relay servers.
2. **HTTP + SSE MCP Client**: `KangChargeCore` talks directly to your charger's `ionbridge-mcp` endpoint to stream per-port watts, voltage, current, fast-charge protocol, cable E-Marker specs, chip temperature, and USB-PD battery state, as well as execute safe port controls.
3. **Offline Demo Mode**: Without hardware connected, the local simulator inside `KangChargeCore` drives realistic live multi-port telemetry across all views and widgets.

### 2.2 Daily Energy Ledger & Cross-Device Sync
1. **Hardware Counter Tracking**: `EnergyLedger` integrates the charger's hardware `session_charge_mwh` counter into daily, per-port, hourly, and weekday totals.
2. **App Group Snapshots**: Live snapshots and energy summaries are shared with WidgetKit and Apple Watch via App Groups so widgets stay fresh without opening extra network sessions.
3. **Optional Private iCloud KVS**: Daily energy history optionally syncs between your Mac and iPhone through Apple's private `NSUbiquitousKeyValueStore`.

### 2.3 Lightweight Static JSON for Energy Equivalents
Energy equivalent comparisons are backed by a simple read-only JSON catalog ([`LeiZiKang/sugarwatt-equivalents`](https://github.com/LeiZiKang/sugarwatt-equivalents)) with an identical bundled offline fallback inside `KangChargeCore`:

| ID | SF Symbol | `kwhPerUnit` | English | 简体中文 |
| --- | --- | ---: | --- | --- |
| `iphone_charge` | `iphone` | `0.017` | iPhone 16 Pro charges | 台 iPhone 充满电 |
| `espresso` | `cup.and.saucer.fill` | `0.025` | Cups of espresso brewed | 杯意式浓缩咖啡 |
| `macbook_charge` | `laptopcomputer` | `0.070` | MacBook Pro full charges | 次 MacBook Pro 满充 |
| `kettle_boil` | `flame.fill` | `0.110` | 1L kettles boiled | 壶 1L 烧开的热水 |
| `ev_km` | `car.fill` | `0.145` | EV highway range | 电动车续航里程 |
| `laundry` | `washer.fill` | `0.850` | Loads of laundry | 桶滚筒洗衣机清洗 |

Want to suggest a new comparison? Open a Pull Request on [sugarwatt-equivalents](https://github.com/LeiZiKang/sugarwatt-equivalents)!
