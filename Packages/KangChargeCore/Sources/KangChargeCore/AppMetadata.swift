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
      "releasesAPIURL": "https://api.github.com/repos/LeiZiKang/SugarWatt/releases/latest",
      "websiteURL": "https://sugarwatt.levicraft.app",
      "license": "MIT",
      "disclaimerEn": "SugarWatt is an independent open-source app and is not affiliated with CANDYSIGN.",
      "disclaimerZh": "SugarWatt 为独立开源应用，与制糖工厂（CANDYSIGN）无隶属关系。",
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
          "url": "https://sugarwatt.levicraft.app",
          "symbol": "globe"
        }
      ],
      "changelog": [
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
            "Added native Siri voice shortcuts to switch charging modes hands-free (e.g. \"Switch SugarWatt to Small Appliance mode\" or Chinese alias \"小电拼\").",
            "Added Apple Watch Digital Crown vertical paging mode cards from the Overview power ring pill.",
            "Redesigned iOS navigation bar with frosted + & ••• controls, Widget Store gallery, SpringBoard jiggle edit mode, and safe detail-only port switching.",
            "Switched Energy Equivalents catalog to the public GitHub feed with automatic mirror fallback and bundled offline rules."
          ],
          "highlightsZh": [
            "新增原生 Siri 语音快捷指令：可直接说「把小电拼切换为小家电模式」，后台通过 MCP 自动切换并语音播报结果。",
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
    public static let changelogFallbackURL = URL(string: "https://sugarwatt.levicraft.app/api/changelog.json")!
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
