import SwiftUI
import KangChargeCore

/// Surface a widget board is rendered on. Drives defaults, spans, and persistence keys.
public enum KCWidgetPlatform: String, Sendable {
    case mac
    case phone
}

/// Size span of a widget tile on the Bento board (like Home Screen widgets).
public enum KCWidgetSpan: String, Codable, Hashable, Sendable {
    /// 1 column (square 1×1)
    case compact
    /// 2 columns (2×1)
    case wide

    public var columns: Int { self == .compact ? 1 : 2 }
}

/// Every board widget. Raw values are persisted — never rename a case.
public enum KCWidgetKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case hero
    case powerRing
    case todayEnergy
    case ports
    case heatmap
    case equivalents
    case portDonut
    case rhythm
    case controls

    public var id: String { rawValue }

    public var title: String { KCWidgetRegistry.descriptor(for: self).title }
    public var symbol: String { KCWidgetRegistry.descriptor(for: self).symbol }
}

/// Static description of one widget: add it here once and it shows up in every Widget Store.
public struct KCWidgetDescriptor: Identifiable, Sendable {
    public let kind: KCWidgetKind
    public let titleEn: String
    public let titleZh: String
    public let summaryEn: String
    public let summaryZh: String
    public let symbol: String
    /// Spans the widget may use on each platform; the first entry is the default.
    public let macSpans: [KCWidgetSpan]
    public let phoneSpans: [KCWidgetSpan]

    public var id: String { kind.rawValue }
    public var title: String { localizedPick(titleEn, titleZh) }
    public var summary: String { localizedPick(summaryEn, summaryZh) }

    public func spans(on platform: KCWidgetPlatform) -> [KCWidgetSpan] {
        platform == .mac ? macSpans : phoneSpans
    }

    public func defaultSpan(on platform: KCWidgetPlatform) -> KCWidgetSpan {
        spans(on: platform).first ?? .wide
    }

    public func supportsResize(on platform: KCWidgetPlatform) -> Bool {
        spans(on: platform).count > 1
    }
}

/// Single source of truth for the cross-platform Bento Widget Store.
public enum KCWidgetRegistry {
    public static let all: [KCWidgetDescriptor] = [
        .init(kind: .hero, titleEn: "Live Power & Curve", titleZh: "实时功率曲线",
              summaryEn: "Total output, headroom and the live load curve.", summaryZh: "总功率、余量与实时负载曲线。",
              symbol: "bolt.circle.fill", macSpans: [.wide], phoneSpans: [.wide]),
        .init(kind: .powerRing, titleEn: "Power Ring", titleZh: "实时功率环",
              summaryEn: "Load ring against the charger's power budget.", summaryZh: "相对总功率预算的负载环。",
              symbol: "gauge.with.dots.needle.67percent", macSpans: [.compact, .wide], phoneSpans: [.compact, .wide]),
        .init(kind: .todayEnergy, titleEn: "Today's Energy", titleZh: "今日用电",
              summaryEn: "Today, last 7 days and lifetime energy.", summaryZh: "今日、近 7 天与累计用电。",
              symbol: "flame.fill", macSpans: [.compact, .wide], phoneSpans: [.compact, .wide]),
        .init(kind: .ports, titleEn: "All 5 Ports", titleZh: "端口列表",
              summaryEn: "Every port with LED load meters and battery rings.", summaryZh: "全部端口、LED 负载灯带与电量环。",
              symbol: "cable.connector", macSpans: [.wide], phoneSpans: [.wide]),
        .init(kind: .heatmap, titleEn: "Calendar Heatmap", titleZh: "每日热力图",
              summaryEn: "GitHub-style daily charging energy.", summaryZh: "GitHub 风格的每日充电热力图。",
              symbol: "calendar", macSpans: [.wide], phoneSpans: [.wide]),
        .init(kind: .equivalents, titleEn: "Energy Equivalents", titleZh: "趣味换算",
              summaryEn: "What your charging energy is worth in real life.", summaryZh: "累计电量相当于什么。",
              symbol: "sparkles", macSpans: [.compact, .wide], phoneSpans: [.wide, .compact]),
        .init(kind: .portDonut, titleEn: "Energy by Port", titleZh: "端口电量环",
              summaryEn: "Cumulative energy share per port.", summaryZh: "各端口累计用电占比。",
              symbol: "chart.pie.fill", macSpans: [.compact, .wide], phoneSpans: [.wide]),
        .init(kind: .rhythm, titleEn: "Charging Rhythm", titleZh: "充电节律",
              summaryEn: "When you charge, by hour or weekday.", summaryZh: "按小时 / 星期的充电规律。",
              symbol: "chart.xyaxis.line", macSpans: [.wide], phoneSpans: [.wide]),
        .init(kind: .controls, titleEn: "Charging Controls", titleZh: "充电控制",
              summaryEn: "Current mode and thermal policy.", summaryZh: "当前模式与温控策略。",
              symbol: "slider.horizontal.3", macSpans: [.compact, .wide], phoneSpans: [.wide, .compact]),
    ]

    public static func descriptor(for kind: KCWidgetKind) -> KCWidgetDescriptor {
        all.first { $0.kind == kind }!
    }

    public static func defaultOrder(for platform: KCWidgetPlatform) -> [KCWidgetKind] {
        switch platform {
        case .mac:
            return [.powerRing, .ports, .portDonut, .heatmap, .hero, .todayEnergy, .controls, .equivalents, .rhythm]
        case .phone:
            return [.hero, .powerRing, .todayEnergy, .ports, .heatmap, .controls, .equivalents, .portDonut, .rhythm]
        }
    }

    public static func defaultEnabled(for platform: KCWidgetPlatform) -> Set<KCWidgetKind> {
        switch platform {
        case .mac: return [.powerRing, .ports, .portDonut, .heatmap]
        case .phone: return [.hero, .ports, .heatmap, .controls]
        }
    }

    /// Persistence keys (the phone key is inherited from iOS 1.2 so existing layouts survive).
    public static func storageKey(for platform: KCWidgetPlatform) -> String {
        switch platform {
        case .mac: return "sugarwatt.mac.bentoLayout.v1"
        case .phone: return "sugarwatt.ios.homeLayout.v2"
        }
    }

    /// Adaptive Bento column count for a canvas width.
    public static func columns(forWidth width: CGFloat, platform: KCWidgetPlatform) -> Int {
        switch platform {
        case .mac: return width >= 980 ? 3 : (width >= 620 ? 2 : 1)
        case .phone: return width >= 640 ? 3 : 2
        }
    }
}

/// One persisted board slot. Coding keys match iOS 1.2 `HomeModuleItem` for layout migration.
public struct KCWidgetItem: Codable, Hashable, Identifiable, Sendable {
    public var module: KCWidgetKind
    public var enabled: Bool
    public var span: KCWidgetSpan
    public var id: String { module.rawValue }

    public var kind: KCWidgetKind { module }

    public init(module: KCWidgetKind, enabled: Bool, span: KCWidgetSpan) {
        self.module = module
        self.enabled = enabled
        self.span = span
    }
}
