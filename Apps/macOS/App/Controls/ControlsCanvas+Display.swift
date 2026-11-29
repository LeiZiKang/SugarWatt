import SwiftUI
import KangChargeCore
import KangChargeUI

extension ControlsCanvas {
    // MARK: - Status Display Card (Industrial Slider + Optional OLED Preview + Hover Tips)

    func priorityAccent(_ mode: StatusDisplayMode) -> Color {
        mode == .animation ? Color.purple : KCStyle.accent
    }

    func prioritySymbol(_ mode: StatusDisplayMode) -> String {
        mode == .animation ? "sparkles" : "bolt.fill"
    }

    func priorityTip(_ mode: StatusDisplayMode) -> String {
        mode == .animation
            ? String(localized: "Shows ambient idle animations on the charger screen whenever possible.")
            : String(localized: "Keeps real-time wattage and port telemetry front and center on the screen.")
    }

    func idleAccent(_ item: IdleDisplay) -> Color {
        switch item {
        case .meteor: return Color.indigo
        case .petals: return Color.pink
        case .life: return Color.mint
        case .clock: return Color.orange
        }
    }

    func idleTip(_ item: IdleDisplay) -> String {
        switch item {
        case .meteor: return String(localized: "Meteor — Drifting starlight trails across the OLED display when idle.")
        case .petals: return String(localized: "Petals — Gentle falling petals ambient animation.")
        case .life: return String(localized: "Life — Classic Conway's Game of Life evolving pixel grid.")
        case .clock: return String(localized: "Clock — Crisp digital desk clock while your charger is idle.")
        }
    }

    var statusDisplayCard: some View {
        let currentLevel = DisplayLevel(rawValue: store.display?.level ?? "") ?? .medium
        let currentPriority = StatusDisplayMode(rawValue: store.display?.displayMode ?? "") ?? .power
        let currentIdle = IdleDisplay(rawValue: store.display?.idleDisplay ?? "") ?? .clock

        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label(String(localized: "Status Display"), systemImage: "display")
                    .font(.headline)
                Spacer()
                Text(currentLevel.localizedName)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(IndustrialBrightnessSlider.color(for: currentLevel).opacity(0.18), in: Capsule())
                    .foregroundStyle(IndustrialBrightnessSlider.color(for: currentLevel))
            }

            // 1. Industrial Brightness Slider (+ optional live OLED brightness preview)
            HStack(alignment: .center, spacing: 18) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(String(localized: "Brightness"))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(localized: "Drag or click LED track"))
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    IndustrialBrightnessSlider(
                        level: Binding(
                            get: { currentLevel },
                            set: { store.setDisplayLevel($0) }
                        )
                    )
                }
                .frame(maxWidth: .infinity)

                if showBrightnessPreview {
                    LiveOLEDPreview(
                        level: currentLevel,
                        priority: currentPriority,
                        idle: currentIdle,
                        idleColor: idleAccent(currentIdle),
                        watts: store.totalPower
                    )
                }
            }

            if store.facts.supportsExtendedDisplay {
                Divider().opacity(0.45)

                // 2. Display Priority + Instant Hover Tip
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 12) {
                        Text(String(localized: "Priority"))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        TactileSegmentedControl(
                            options: StatusDisplayMode.allCases,
                            selection: Binding(
                                get: { currentPriority },
                                set: { store.setStatusDisplayMode($0) }
                            ),
                            title: { $0.localizedName },
                            symbol: { prioritySymbol($0) },
                            accentColor: { priorityAccent($0) },
                            tooltip: { priorityTip($0) },
                            onHoverOption: { hoveredPriority = $0 }
                        )
                        .frame(width: 240)
                    }

                    let tipPriority = hoveredPriority ?? currentPriority
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle")
                            .font(.caption2)
                            .foregroundStyle(priorityAccent(tipPriority))
                        Text(priorityTip(tipPriority))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .animation(.easeInOut(duration: 0.15), value: tipPriority)
                }

                // 3. Visual Mini OLED Idle Screen Tiles + Instant Hover Tip
                VStack(alignment: .leading, spacing: 8) {
                    Text(String(localized: "Idle Screen"))
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.secondary)

                    HStack(spacing: 10) {
                        ForEach(IdleDisplay.allCases) { item in
                            IdleScreenTile(
                                item: item,
                                accentColor: idleAccent(item),
                                tip: idleTip(item),
                                isSelected: currentIdle == item,
                                onHoverChanged: { hovering in
                                    hoveredIdle = hovering ? item : (hoveredIdle == item ? nil : hoveredIdle)
                                }
                            ) {
                                withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) {
                                    store.setIdleDisplay(item)
                                }
                            }
                        }
                    }

                    let tipIdle = hoveredIdle ?? currentIdle
                    HStack(spacing: 6) {
                        Image(systemName: tipIdle.symbol)
                            .font(.caption2)
                            .foregroundStyle(idleAccent(tipIdle))
                        Text(idleTip(tipIdle))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .animation(.easeInOut(duration: 0.15), value: tipIdle)
                }

                Divider().opacity(0.45)

                // 4. Hourly Chime with brief helper caption
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Hourly Chime"))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(String(localized: "Plays a gentle tone on the charger at the top of every hour."))
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Spacer()
                    Toggle("", isOn: Binding(
                        get: { store.display?.hourlyChime ?? false },
                        set: { store.setHourlyChime($0) }
                    ))
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .controlSize(.small)
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(cardSurface)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(cardBorder, lineWidth: 1))
        )
        .disabled(store.display == nil)
        .opacity(store.display == nil ? 0.5 : 1)
    }
}
