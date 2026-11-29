import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

/// Package-internal bilingual helper.
func L(_ en: String, _ zh: String) -> String {
    Locale.kcPrefersChinese ? zh : en
}

/// Warm ceramic widget surface with a faint vermilion corner glow.
public struct KCWidgetSurface: View {
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        KCStyle.canvasBackground(for: colorScheme)
            .overlay(alignment: .topTrailing) {
                RadialGradient(
                    colors: [KCStyle.accent.opacity(colorScheme == .dark ? 0.08 : 0.05), .clear],
                    center: .topTrailing,
                    startRadius: 0,
                    endRadius: 210
                )
            }
    }
}

/// Shown when the widget extension has no charger configured yet.
public struct KCWidgetSetupPrompt: View {
    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: "bolt.slash")
                .font(.title3)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Text("SugarWatt")
                .font(.callout.weight(.semibold))
            Text(L("Open SugarWatt to connect your charger.", "打开 SugarWatt 粘贴 MCP 地址完成连接。"))
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// Device name header with accent bolt.
struct KCWidgetHeader: View {
    let name: String

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "bolt.fill")
                .foregroundStyle(KCStyle.accent)
                .widgetAccentable()
            Text(name)
                .lineLimit(1)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(.secondary)
    }
}

/// Live / stale status dot.
struct KCWidgetStatus: View {
    let entry: KCWidgetEntry

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(entry.isStale ? Color.secondary : KCStyle.charging)
                .frame(width: 5, height: 5)
            if entry.isStale {
                Text(entry.snapshot.fetchedAt, style: .relative)
            } else {
                Text(L("Live", "在线")).foregroundStyle(KCStyle.charging)
            }
        }
        .font(.caption2.weight(.medium))
        .lineLimit(1)
    }
}

/// Accent load ring with centered percentage.
struct KCWidgetLoadRing: View {
    let fraction: Double
    var size: CGFloat = 46
    var lineWidth: CGFloat = 5

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.09), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(KCStyle.accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(Int((fraction * 100).rounded()))%")
                .font(.system(size: size * 0.24, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .frame(width: size, height: size)
    }
}
