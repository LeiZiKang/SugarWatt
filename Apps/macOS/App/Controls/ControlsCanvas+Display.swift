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
            ? L("Shows ambient idle animations on the charger screen whenever possible.", "优先展示酷炫待机动画，桌面氛围感更强。")
            : L("Keeps real-time wattage and port telemetry front and center on the screen.", "始终优先展示实时功率与端口读数，数据一目了然。")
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
        case .meteor: return L("Meteor — Drifting starlight trails across the OLED display when idle.", "流星 — 待机时屏幕划过微光流星轨迹。")
        case .petals: return L("Petals — Gentle falling petals ambient animation.", "落花 — 待机时柔和飘落的像素花瓣动画。")
        case .life: return L("Life — Classic Conway's Game of Life evolving pixel grid.", "生命游戏 — 经典的康威生命游戏元胞自动机演化画面。")
        case .clock: return L("Clock — Crisp digital desk clock while your charger is idle.", "时间 — 待机时化身为极简桌面数字时钟。")
        }
    }

    var statusDisplayCard: some View {
        let currentLevel = DisplayLevel(rawValue: store.display?.level ?? "") ?? .medium
        let currentPriority = StatusDisplayMode(rawValue: store.display?.displayMode ?? "") ?? .power
        let currentIdle = IdleDisplay(rawValue: store.display?.idleDisplay ?? "") ?? .clock

        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                Label(L("Status Display", "状态屏"), systemImage: "display")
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
                        Text(L("Brightness", "屏幕亮度"))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(L("Drag or click LED track", "可拖动滑块或直接点按档位"))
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
                        Text(L("Priority", "屏显优先"))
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
                    Text(L("Idle Screen", "待机屏保"))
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
                        Text(L("Hourly Chime", "整点报时"))
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                        Text(L("Plays a gentle tone on the charger at the top of every hour.", "每逢整点时，小电拼发出轻柔提示音报时。"))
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
