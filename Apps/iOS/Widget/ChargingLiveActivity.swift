import SwiftUI
import WidgetKit
import ActivityKit
import KangChargeCore
import KangChargeUI

/// Charging Live Activity: Lock Screen banner (also used full screen in StandBy) and Dynamic Island.
struct ChargingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChargingActivityAttributes.self) { context in
            ChargingActivityLockScreen(attributes: context.attributes, state: context.state, isStale: context.isStale)
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(KCStyle.accent)
                .widgetURL(URL(string: "kangcharge://home"))
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(KCFormat.watts(state.totalWatts))
                            .font(.system(.title, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("W").font(.headline).foregroundStyle(.secondary)
                    }
                    .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if let mode = state.mode {
                        Label(mode.shortName, systemImage: mode.symbol)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(mode.accentColor)
                            .padding(.trailing, 4)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(value: min(state.totalWatts, context.attributes.maxWatts), total: max(context.attributes.maxWatts, 1))
                            .tint(KCStyle.accent)
                        Text(subtitle(state))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "bolt.fill").foregroundStyle(KCStyle.accent)
            } compactTrailing: {
                Text("\(Int(state.totalWatts.rounded()))W")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            } minimal: {
                Text("\(Int(state.totalWatts.rounded()))")
                    .font(.caption2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(KCStyle.accent)
            }
            .widgetURL(URL(string: "kangcharge://home"))
            .keylineTint(KCStyle.accent)
        }
    }

    private func subtitle(_ state: ChargingActivityAttributes.ContentState) -> String {
        if let device = state.topDeviceName {
            return String(localized: "\(state.chargingCount) charging · \(device)")
        }
        return String(localized: "\(state.chargingCount) charging")
    }
}

struct ChargingActivityLockScreen: View {
    let attributes: ChargingActivityAttributes
    let state: ChargingActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Label(attributes.chargerName, systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KCStyle.accent)
                    .lineLimit(1)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(KCFormat.watts(state.totalWatts))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .minimumScaleFactor(0.6)
                    Text("W")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                ProgressView(value: min(state.totalWatts, attributes.maxWatts), total: max(attributes.maxWatts, 1))
                    .tint(KCStyle.accent)
            }
            VStack(alignment: .trailing, spacing: 6) {
                if let mode = state.mode {
                    Label(mode.shortName, systemImage: mode.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(mode.accentColor)
                        .lineLimit(1)
                }
                Text("\(state.chargingCount) charging")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if isStale {
                    Text("Updated \(state.updatedAt, style: .relative) ago")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.trailing)
                }
            }
        }
        .padding(16)
        .opacity(isStale ? 0.7 : 1)
    }
}

#Preview("Live Activity · Lock Screen", as: .content, using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now)
    ChargingActivityAttributes.ContentState(totalWatts: 18.2, chargingCount: 1, modeRaw: 1, topDeviceName: "iPhone 16 Pro", updatedAt: .now)
}

#Preview("Live Activity · Dynamic Island", as: .dynamicIsland(.expanded), using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now)
}
