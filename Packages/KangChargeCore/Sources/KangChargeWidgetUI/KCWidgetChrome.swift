import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI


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
            Text(String(localized: "Open SugarWatt to connect your charger.", bundle: .module))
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

/// Freshness dot plus the reading's age ("Just now", "3 min ago"). Widgets only refresh every
/// few minutes, so they never claim to be live; the age counts up through per-minute entries.
struct KCWidgetStatus: View {
    let entry: KCWidgetEntry

    var body: some View {
        let fresh = !entry.isStale && entry.dataAge < KCDataAge.freshInterval * 2
        HStack(spacing: 4) {
            Circle()
                .fill(fresh ? KCStyle.charging : Color.secondary)
                .frame(width: 5, height: 5)
            Text(entry.dataAgeLabel)
                .foregroundStyle(fresh ? AnyShapeStyle(KCStyle.charging) : AnyShapeStyle(.secondary))
        }
        .font(.caption2.weight(.medium))
        .lineLimit(1)
    }
}

/// Load gauge for desktop / Home Screen widgets. Follows the style picked in the app's Settings
/// (shared through the App Group).
struct KCWidgetLoadGauge: View {
    let watts: Double
    let maxWatts: Double
    var size: CGFloat = 46

    var body: some View {
        KCStoredPowerGauge(watts: watts, maxWatts: maxWatts)
            .frame(width: size * 1.15, height: size * 1.15)
    }
}
