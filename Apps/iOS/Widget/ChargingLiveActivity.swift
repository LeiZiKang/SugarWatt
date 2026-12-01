import SwiftUI
import WidgetKit
import ActivityKit
import KangChargeCore
import KangChargeUI

/// Charging Live Activity: Lock Screen banner (also used full screen in StandBy) and Dynamic Island.
/// Views live in `KangChargeUI/Power/KCLiveActivityStyles.swift`.
struct ChargingLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ChargingActivityAttributes.self) { context in
            let model = KCLiveChargeModel(attributes: context.attributes, state: context.state)
            KCStoredLiveActivityLockScreen(model: model)
                .opacity(context.isStale ? 0.7 : 1)
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(KCStyle.accent)
                .widgetURL(URL(string: "kangcharge://home"))
        } dynamicIsland: { context in
            let parts = KCLiveIslandParts(model: KCLiveChargeModel(attributes: context.attributes, state: context.state))
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { parts.expandedLeading }
                DynamicIslandExpandedRegion(.trailing) { parts.expandedTrailing }
                DynamicIslandExpandedRegion(.bottom) { parts.expandedBottom }
            } compactLeading: {
                parts.compactLeading
            } compactTrailing: {
                parts.compactTrailing
            } minimal: {
                parts.minimal
            }
            .widgetURL(URL(string: "kangcharge://home"))
            .keylineTint(KCStyle.accent)
        }
    }
}

private let previewPorts: [ChargingActivityAttributes.ContentState.PortWatts] = [
    .init(label: "C1", watts: 61.4, isUSBA: false),
    .init(label: "C2", watts: 18.2, isUSBA: false),
    .init(label: "C3", watts: 8.0, isUSBA: false),
    .init(label: "C4", watts: 0, isUSBA: false),
    .init(label: "A", watts: 4.8, isUSBA: true)
]

#Preview("Live Activity · Lock Screen", as: .content, using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now, ports: previewPorts)
    ChargingActivityAttributes.ContentState(totalWatts: 18.2, chargingCount: 1, modeRaw: 1, topDeviceName: "iPhone 16 Pro", updatedAt: .now.addingTimeInterval(-7 * 60))
}

#Preview("Live Activity · Dynamic Island", as: .dynamicIsland(.expanded), using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now, ports: previewPorts)
}

#Preview("Live Activity · Island Compact", as: .dynamicIsland(.compact), using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now, ports: previewPorts)
}

#Preview("Live Activity · Island Minimal", as: .dynamicIsland(.minimal), using: ChargingActivityAttributes(chargerName: "Desk Charger", maxWatts: 160)) {
    ChargingLiveActivity()
} contentStates: {
    ChargingActivityAttributes.ContentState(totalWatts: 92.4, chargingCount: 4, modeRaw: 0, topDeviceName: "MacBook Pro", updatedAt: .now, ports: previewPorts)
}
