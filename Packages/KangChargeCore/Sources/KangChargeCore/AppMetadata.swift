import Foundation

/// Target Apple platform used to filter changelog entries and platform-specific metadata.
public enum AppPlatform: String, Codable, CaseIterable, Hashable, Sendable {
    case macOS
    case iOS
    case watchOS

    public var displayName: String {
        switch self {
        case .macOS: return "macOS"
        case .iOS: return "iOS"
        case .watchOS: return "watchOS"
        }
    }
}

/// Declarative external link rendered inside the Settings / About section.
public struct AppSettingsLink: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let titleEn: String
    public let titleZh: String
    public let url: URL
    public let symbol: String

    public var localizedTitle: String {
        Locale.kcPrefersChinese ? titleZh : titleEn
    }
}

/// Single release entry shown in the in-app What's New / Changelog sheet.
public struct AppChangelogRelease: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let version: String
    public let build: String?
    public let date: String
    public let platforms: [AppPlatform]
    public let titleEn: String
    public let titleZh: String
    public let highlightsEn: [String]
    public let highlightsZh: [String]

    public var localizedTitle: String {
        Locale.kcPrefersChinese ? titleZh : titleEn
    }

    public var localizedHighlights: [String] {
        Locale.kcPrefersChinese ? highlightsZh : highlightsEn
    }

    public var formattedVersion: String {
        if let build, !build.isEmpty {
            return "v\(version) (\(build))"
        }
        return "v\(version)"
    }
}

/// Single JSON-backed configuration model for app metadata, links, and release history.
public struct AppSettingsConfig: Codable, Hashable, Sendable {
    public let appName: String
    public let repositoryURL: URL
    public let releasesURL: URL
    public let releasesAPIURL: URL
    public let websiteURL: URL
    public let license: String
    public let disclaimerEn: String
    public let disclaimerZh: String
    public let links: [AppSettingsLink]
    public let changelog: [AppChangelogRelease]

    public var localizedDisclaimer: String {
        Locale.kcPrefersChinese ? disclaimerZh : disclaimerEn
    }
}

/// Canonical source of truth for SugarWatt Settings metadata and release changelogs.
public enum AppMetadataStore {
    /// Declarative JSON document defining all public URLs, About links, and release changelogs.
    public static let bundledJSON: String = #"""
    {
      "appName": "SugarWatt",
      "repositoryURL": "https://github.com/LeiZiKang/SugarWatt",
      "releasesURL": "https://github.com/LeiZiKang/SugarWatt/releases",
      "releasesAPIURL": "https://api.github.com/repos/LeiZiKang/SugarWatt/releases?per_page=30",
      "websiteURL": "https://leizikang.github.io/SugarWatt/",
      "license": "MIT",
      "disclaimerEn": "SugarWatt is an independent, unofficial open-source app and is not affiliated with, endorsed by, or sponsored by CANDYSIGN. All trademarks belong to their respective owners. Port and mode controls act on real hardware; use them at your own risk.",
      "disclaimerZh": "SugarWatt 为独立非官方开源应用，与制糖工厂（CANDYSIGN）无任何隶属、背书或赞助关系，所有商标归各自权利人所有。端口与模式控制会作用于真实硬件，风险由你自行承担。",
      "links": [
        {
          "id": "github_source",
          "titleEn": "Source Code on GitHub",
          "titleZh": "GitHub 开源仓库",
          "url": "https://github.com/LeiZiKang/SugarWatt",
          "symbol": "chevron.left.forwardslash.chevron.right"
        },
        {
          "id": "website",
          "titleEn": "SugarWatt Website",
          "titleZh": "SugarWatt 官网",
          "url": "https://leizikang.github.io/SugarWatt/",
          "symbol": "globe"
        },
        {
          "id": "privacy",
          "titleEn": "Privacy Policy",
          "titleZh": "隐私政策",
          "url": "https://leizikang.github.io/SugarWatt/privacy/",
          "symbol": "hand.raised"
        },
        {
          "id": "terms",
          "titleEn": "Terms of Use",
          "titleZh": "使用条款",
          "url": "https://leizikang.github.io/SugarWatt/terms/",
          "symbol": "doc.text"
        }
      ],
      "changelog": [
        {
          "id": "macos-2.2.2",
          "version": "2.2.2",
          "date": "2026-12-25",
          "platforms": ["macOS"],
          "titleEn": "Reliable Mode Sync & GitHub Pages",
          "titleZh": "跨端充电模式同步修复与开源官网迁移",
          "highlightsEn": [
            "Fixed bidirectional iCloud charging mode sync across Mac, iPhone, and Apple Watch on launch, wake, and foregrounding.",
            "Fixed long-running macOS memory growth by replacing rolling Swift Charts views with pure SwiftUI Canvas rendering.",
            "Updated website, privacy policy, and terms links to the open-source GitHub Pages site."
          ],
          "highlightsZh": [
            "修复 Mac、iPhone 与 Apple Watch 之间通过 iCloud 同步充电模式不一致的问题，支持启动、唤醒与切回前台双向对齐。",
            "用纯 SwiftUI Canvas 重写实时功率折线图，彻底解决长期后台驻留的内存增长问题。",
            "将应用内官网、隐私政策与使用条款链接迁移至开源 GitHub Pages 站点。"
          ]
        },
        {
          "id": "ios-1.3.2",
          "version": "1.3.2",
          "date": "2026-12-25",
          "platforms": ["iOS", "watchOS"],
          "titleEn": "Reliable Mode Sync & GitHub Pages",
          "titleZh": "跨端充电模式同步修复与开源官网迁移",
          "highlightsEn": [
            "Fixed bidirectional iCloud charging mode sync across iPhone, Apple Watch, and Mac, and isolated Demo Mode from overwriting real synced state.",
            "Switched live load charts to lightweight pure SwiftUI Canvas rendering.",
            "Updated website, privacy policy, and terms links to the open-source GitHub Pages site."
          ],
          "highlightsZh": [
            "修复 iPhone、Apple Watch 与 Mac 间通过 iCloud 同步充电模式不一致的问题，并隔离演示模式避免覆盖真实同步状态。",
            "实时功率图表切换为轻量级纯 SwiftUI Canvas 绘制。",
            "将应用内官网、隐私政策与使用条款链接迁移至开源 GitHub Pages 站点。"
          ]
        },
        {
          "id": "macos-2.2.1",
          "version": "2.2.1",
          "date": "2026-12-17",
          "platforms": ["macOS"],
          "titleEn": "This Mac Power",
          "titleZh": "本机实时功率",
          "highlightsEn": [
            "See Mac usage and incoming power on supported Macs, even before connecting a desk charger.",
            "Check battery flow in Overview or the menu bar. Choose Mac Power Capsule or Desk Charger Wattage in Settings."
          ],
          "highlightsZh": [
            "在支持的 Mac 上，无需连接桌面充电器即可查看本机使用功率与当前供电。",
            "在总览或菜单栏查看电池充放电情况。可在设置中切换本机功率胶囊与桌面充电器功率。"
          ]
        },
        {
          "id": "macos-2.2.0",
          "version": "2.2.0",
          "date": "2026-11-29",
          "platforms": ["macOS"],
          "titleEn": "Bento Overview, Car-Style Power Gauge & Widget Store",
          "titleZh": "Bento 自由卡片总览、车载式功率仪表盘与组件商店",
          "highlightsEn": [
            "New adaptive Bento Overview: free-composition widget cards that reflow from 3 to 2 to 1 columns as the window narrows.",
            "New car-style power gauge (Speedometer or Tachometer, choose in Settings) on Overview and desktop widgets, so load no longer looks like a battery level.",
            "Added a Widget Store to add, remove, reorder and resize (1×1 / 2×1) Overview cards, with your layout saved automatically.",
            "Split floating dock: charging mode capsule on the left, Refresh, Widget Store and Settings on the right.",
            "Desktop-density Live Power card with a live load chart (Y/X axes on wide cards, hover readout) and a Charging / Session / Today stat strip.",
            "Under the hood: one shared widget board for Mac and iPhone, Swift 6 strict concurrency, and a single unified Xcode project.",
            "Overview editing now has a Done button (Esc or clicking empty space also works), and each charging mode uses one name everywhere.",
            "Optional floating power pill at the top of the screen (Settings → General): live watts and the current mode; click to open SugarWatt, drag to move.",
            "SugarWatt for Mac and its widgets now follow your system language: the Chinese interface no longer falls back to English.",
            "New: optional notification when a device finishes charging (Settings → General). Siri and Shortcuts now ask before turning a port off, and Settings links to the Privacy Policy and Terms of Use.",
            "The charging mode now syncs between your Mac and iPhone via iCloud, with a tip explaining it is the last mode you set. VoiceOver can read the gauges, charts and brightness slider."
          ],
          "highlightsZh": [
            "全新自适应 Bento 总览：自由组合的组件卡片，窗口变窄时自动从 3 列重排为 2 列、1 列。",
            "全新车载式功率仪表盘（速度表 / 转速表可在设置中切换），用于总览页和桌面小组件，负载不再被误看成电量。",
            "新增组件商店：可添加、移除、拖动排序并切换 1×1 / 2×1 尺寸，布局自动保存。",
            "分体悬浮 Dock：左侧充电模式胶囊，右侧刷新、组件商店与设置。",
            "桌面级实时功率卡片：实时负载曲线（宽卡片显示坐标轴，悬停读数）以及「充电中 / 本次 / 今日」数据条。",
            "底层升级：Mac 与 iPhone 共用同一套组件看板，全面启用 Swift 6 严格并发，并合并为单一 Xcode 工程。",
            "总览编辑模式新增「完成」按钮（也可按 Esc 或点击空白处退出），各充电模式在所有位置统一名称。",
            "新增可选的屏幕悬浮胶囊（设置 → 通用）：显示实时功率与当前模式，点击打开 SugarWatt，拖动可移动位置。",
            "Mac 版及其小组件现在跟随系统语言，中文界面不会再显示成英文。",
            "新增：设备充满时可选通知（设置 → 通用）。Siri 与快捷指令关闭端口前会先确认；设置中新增隐私政策与使用条款链接。",
            "充电模式通过 iCloud 在 Mac 与 iPhone 间同步，并提示这是你上次设置的模式；VoiceOver 可以朗读仪表盘、图表和亮度滑条。"
          ]
        },
        {
          "id": "ios-1.3.1",
          "version": "1.3.1",
          "date": "2026-12-01",
          "platforms": ["iOS", "watchOS"],
          "titleEn": "Charge-Complete Alerts & Clearer Widgets",
          "titleZh": "充满提醒与更清晰的小组件",
          "highlightsEn": [
            "New: optional notification when a device finishes charging, for example when your iPhone is full (Settings → Notifications).",
            "Widgets and the Live Activity now always show how old the reading is (\"Just now\", \"3 min ago\").",
            "Siri and Shortcuts now ask before turning a port off.",
            "Settings links to the Privacy Policy and Terms of Use.",
            "New Siri & Shortcuts tips in Settings, including how to call SugarWatt by a name of your own.",
            "The charging mode now syncs between your iPhone and Mac via iCloud, and a small tip explains it is the last mode you set (the charger can't report it).",
            "Rotating your iPhone no longer resets the open tab, sheets or edit mode, and VoiceOver can read the gauges, charts and brightness slider."
          ],
          "highlightsZh": [
            "新增：设备充满时可选通知，例如 iPhone 充满时（设置 → 通知）。",
            "小组件与实时活动始终显示数据时间（「刚刚」「3 分钟前」）。",
            "Siri 与快捷指令关闭端口前会先确认。",
            "设置中新增隐私政策与使用条款链接。",
            "设置中新增「Siri 与快捷指令」说明，教你用自己起的名字呼叫 SugarWatt。",
            "充电模式通过 iCloud 在 iPhone 与 Mac 间同步，并新增小提示：这里显示的是你上次设置的模式（充电器无法回报当前模式）。",
            "旋转 iPhone 不再重置当前标签页、弹窗和编辑状态；VoiceOver 可以朗读仪表盘、图表和亮度滑条。"
          ]
        },
        {
          "id": "ios-1.3.0",
          "version": "1.3.0",
          "date": "2026-11-29",
          "platforms": ["iOS", "watchOS"],
          "titleEn": "Liquid Glass Tabs, Fitness-Style Editing & Power Gauge",
          "titleZh": "Liquid Glass 标签栏、健身式编辑与功率仪表盘",
          "highlightsEn": [
            "Redesigned home with Liquid Glass tabs: Overview, Energy and Controls. Your ports now live right on Overview.",
            "Edit Overview like the Fitness app: tap +, cards gently jiggle, drag to reorder, tap − to remove, and add new cards from the gallery.",
            "New car-style power gauge (Speedometer or Tachometer, choose in Settings) on Overview, the StandBy desk and Home Screen widgets.",
            "New Controls tab: switch charging mode and thermal policy in one tap, and set the charger's screen brightness, idle screen and hourly chime. Hardware details now live in Settings.",
            "Under the hood: Swift 6 strict concurrency and one widget catalog shared with SugarWatt for Mac. Your layout, widgets and Siri shortcuts carry over.",
            "Controls now shows all five charging modes at once, and both thermal policies explain what they do.",
            "Fixes: tap anywhere on a gallery card to add it, fun equivalents no longer get cut off, and going offline shows one notice instead of repeating, with Retry for screen settings.",
            "Tap the power gauge for a full-screen live chart with time and watt axes; drag along the curve to read any moment.",
            "New charging Live Activity on the Lock Screen (three styles: Ports, Gauge or LED Meter, chosen in Settings) and in the Dynamic Island (capacity ring when compact), a big-number StandBy widget, and a StandBy Mode entrance when you turn your iPhone sideways."
          ],
          "highlightsZh": [
            "全新 Liquid Glass 标签栏首页：总览、用电、控制三页，端口列表直接放在总览里。",
            "像健身 App 一样编辑总览：点 + 进入编辑，卡片轻轻抖动，拖动排序、点 − 移除，并可从卡片画廊添加新卡片。",
            "全新车载式功率仪表盘（速度表 / 转速表可在设置中切换），用于总览、横屏桌面模式和主屏小组件。",
            "新增「控制」页：一键切换充电模式与温控策略，还能调节充电器屏幕亮度、待机屏保与整点报时；硬件信息移至设置。",
            "底层升级：全面启用 Swift 6 严格并发，并与 Mac 版共用同一份组件目录；原有布局、小组件与 Siri 快捷指令全部保留。",
            "「控制」页一次显示全部 5 种充电模式，两种温控策略都附上说明。",
            "修复：点击卡片画廊里卡片的任意位置即可添加；趣味换算不再被截断；充电器离线只提示一次，屏幕设置加载失败可重试。",
            "点击功率仪表盘即可进入全屏实时曲线，带时间轴与功率轴，沿曲线拖动可查看任意时刻。",
            "新增充电实时活动：锁定屏幕有端口、仪表盘、LED 灯条三种样式（在设置中切换），灵动岛收起时显示容量圆环；另有待机大数字小组件，以及横放 iPhone 时的「待机模式」入场动画。"
          ]
        },
        {
          "id": "macos-2.1.0",
          "version": "2.1.0",
          "build": "5",
          "date": "2026-11-29",
          "platforms": ["macOS"],
          "titleEn": "Tactile Controls, All-5 Dock & Matrix Widget",
          "titleZh": "触控式设备面板、5 模式 Dock 与工业矩阵小组件",
          "highlightsEn": [
            "Redesigned bottom Floating Control Dock with all 5 charging modes (including Small Appliance & C1 Only), clear active pill highlight, and distinct thermal policy chip.",
            "Upgraded Large Desktop Widget with device-aware icons, USB-PD battery progress rings, session Wh, and 6-segment industrial LED pressure meters.",
            "Added tactile Controls deck with 4-stop LED brightness slider, live OLED preview, and pure SwiftUI 160W power allocation donut.",
            "Switched Energy Equivalents catalog to the public GitHub feed with automatic mirror fallback and bundled offline rules."
          ],
          "highlightsZh": [
            "全新底部快捷控制 Dock：完整展示全部 5 种充电模式（含小家电与独享 C1），明确区分当前模式高亮与独立温控策略标签。",
            "升级大号桌面小组件：支持识别设备图标 + USB-PD 电量进度环、本次已充 Wh 读数，以及 6 格工业风 LED 点阵压力条。",
            "新增触控式设备控制面板：4 档实体亮度滑块 + 实时 OLED 预览，以及纯 SwiftUI 160W 功率分配圆环。",
            "趣味道理换算（Energy Equivalents）切换至公开 GitHub 仓库源，并内置自动镜像重试与离线兜底。"
          ]
        },
        {
          "id": "ios-1.2.0",
          "version": "1.2.0",
          "build": "4",
          "date": "2026-11-29",
          "platforms": ["iOS", "watchOS"],
          "titleEn": "Siri Voice Modes, Watch Crown Cards & Widget Store",
          "titleZh": "Siri 语音切模式、表冠翻页卡片与小组件商店",
          "highlightsEn": [
            "Added native Siri voice shortcuts to switch charging modes hands-free (e.g. \"Switch SugarWatt to Small Appliance mode\").",
            "Added Apple Watch Digital Crown vertical paging mode cards from the Overview power ring pill.",
            "Redesigned iOS navigation bar with frosted + & ••• controls, Widget Store gallery, SpringBoard jiggle edit mode, and safe detail-only port switching.",
            "Switched Energy Equivalents catalog to the public GitHub feed with automatic mirror fallback and bundled offline rules."
          ],
          "highlightsZh": [
            "新增原生 Siri 语音快捷指令：可直接说「把 SugarWatt 切换为小家电模式」，后台通过 MCP 自动切换并语音播报结果。",
            "Apple Watch 新增表冠切模式：首页圆环下方点击模式胶囊，即可用数码表冠上下翻页切换 5 种充电模式。",
            "重构 iOS 首页磨砂导航栏、小组件商店画廊、SpringBoard 抖动编辑动效与安全防误触端口开关。",
            "趣味道理换算切换至公开 GitHub 仓库源，支持自动镜像重试与离线兜底。"
          ]
        },
        {
          "id": "macos-2.0.0",
          "version": "2.0.0",
          "build": "1",
          "date": "2026-11-27",
          "platforms": ["macOS"],
          "titleEn": "SugarWatt for Mac Initial Release",
          "titleZh": "SugarWatt for Mac 首个正式版",
          "highlightsEn": [
            "Real-time CANDYSIGN CoCan MCP telemetry with live load sparkline and 5-port LED pressure meters.",
            "Daily Energy GitHub-style contribution heatmap with private iCloud Key-Value Store sync.",
            "Menu bar popover, interactive Desktop Widgets, and offline Sample Data mode."
          ],
          "highlightsZh": [
            "基于官方 MCP 协议的实时功率监控、负载曲线与 5 口工业风 LED 压力条。",
            "GitHub 风格每日用电热力图，支持私有 iCloud 跨设备自动合并同步。",
            "原生菜单栏面板、可交互桌面小组件与免硬件示例体验模式。"
          ]
        },
        {
          "id": "ios-1.1.0",
          "version": "1.1.0",
          "build": "1",
          "date": "2026-11-27",
          "platforms": ["iOS", "watchOS"],
          "titleEn": "SugarWatt for iOS & Apple Watch Initial Release",
          "titleZh": "SugarWatt iOS 与 Apple Watch 首个正式版",
          "highlightsEn": [
            "Modular iPhone dashboard with live per-port wattage, PD protocol telemetry, and StandBy landscape desk mode.",
            "Apple Watch companion app with sculpted power ring, 5-port cards, and daily energy strip.",
            "Home Screen & Watch complications with iCloud daily energy sync."
          ],
          "highlightsZh": [
            "模块化 iPhone 看板，支持单口实时功率、PD 协议详情与横屏桌搭 StandBy 模式。",
            "Apple Watch 独立伴侣应用：标志性环形功率表、5 口状态卡片与每日用电柱状图。",
            "支持桌面 / 表盘小组件与 iCloud 每日用电同步。"
          ]
        }
      ]
    }
    """#

    /// Decoded canonical settings configuration from `bundledJSON`.
    public static let current: AppSettingsConfig = {
        let data = Data(bundledJSON.utf8)
        do {
            return try JSONDecoder().decode(AppSettingsConfig.self, from: data)
        } catch {
            fatalError("Failed to decode AppMetadataStore.bundledJSON: \(error)")
        }
    }()

    /// Primary remote changelog JSON hosted in the public SugarWatt repository.
    public static let changelogRemoteURL = URL(string: "https://raw.githubusercontent.com/LeiZiKang/SugarWatt/main/changelog.json")!
    /// Secondary mirror fallback used when the primary GitHub raw endpoint is unreachable.
    public static let changelogFallbackURL = URL(string: "https://leizikang.github.io/SugarWatt/api/changelog.json")!
    public static let changelogRemoteURLs: [URL] = [changelogRemoteURL, changelogFallbackURL]
    private static let changelogCacheKey = "sugarwatt.changelog.cache.v1"

    /// Active changelog entries: cached remote JSON if available, otherwise bundled offline entries.
    public static func activeChangelog() -> [AppChangelogRelease] {
        if let data = AppConfig.defaults.data(forKey: changelogCacheKey),
           let decoded = try? JSONDecoder().decode([AppChangelogRelease].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        return current.changelog
    }

    /// Fetches the latest remote changelog.json (GitHub primary -> secondary mirror fallback).
    /// Returns true if fresh entries were fetched and cached.
    @discardableResult
    public static func refreshChangelogIfAvailable() async -> Bool {
        for url in changelogRemoteURLs {
            var request = URLRequest(url: url)
            request.timeoutInterval = 6
            request.cachePolicy = .reloadIgnoringLocalCacheData
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse,
                      http.statusCode == 200,
                      data.count <= 65_536 else { continue }
                let decoded = try JSONDecoder().decode([AppChangelogRelease].self, from: data)
                let sanitized = Array(decoded.prefix(40)).filter { !$0.id.isEmpty && !$0.version.isEmpty }
                guard !sanitized.isEmpty else { continue }
                if let encoded = try? JSONEncoder().encode(sanitized) {
                    AppConfig.defaults.set(encoded, forKey: changelogCacheKey)
                }
                return true
            } catch {
                continue
            }
        }
        return false
    }

    /// Returns release entries relevant to the requested platform (iOS includes watchOS).
    public static func changelog(for platform: AppPlatform) -> [AppChangelogRelease] {
        activeChangelog().filter { release in
            switch platform {
            case .macOS:
                return release.platforms.contains(.macOS)
            case .iOS:
                return release.platforms.contains(.iOS) || release.platforms.contains(.watchOS)
            case .watchOS:
                return release.platforms.contains(.watchOS)
            }
        }
    }

    /// Formats the running app's marketing version and build number (e.g. "1.2.0 (4)").
    public static func formattedAppVersion(bundle: Bundle = .main, fallback: String = "1.0.0") -> String {
        let version = bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? fallback
        if let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String, !build.isEmpty {
            return "\(version) (\(build))"
        }
        return version
    }
}
