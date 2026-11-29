import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - Apple Music-Style Floating Frosted Control Capsule (Option A: All-5 Recessed Track)

struct FloatingControlBar: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var hoveredStrategy: ChargingStrategy?
    @State private var hoveredThermal = false
    @State private var confirmingStrategy: ChargingStrategy?

    private var currentStrategy: ChargingStrategy { store.lastStrategy ?? .fast }

    var body: some View {
        HStack(spacing: 12) {
            // Left: Live power summary
            HStack(spacing: 7) {
                StatusDot(connection: store.connection)
                Text("\(KCFormat.watts(store.totalPower)) W")
                    .font(.callout.weight(.semibold))
                    .monospacedDigit()
            }

            Divider().frame(height: 16)

            // Center: All 5 charging modes in a recessed track with elevated active pill
            HStack(spacing: 3) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    let isActive = currentStrategy == strategy
                    let isHovered = hoveredStrategy == strategy
                    Button {
                        if isActive { return }
                        if strategy.needsConfirmation { confirmingStrategy = strategy }
                        else { store.setStrategy(strategy) }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: strategy.symbol)
                                .font(.system(size: 11, weight: isActive ? .semibold : .regular))
                                .foregroundStyle(isActive ? KCStyle.accent : .secondary)
                            Text(compactLabel(for: strategy))
                                .font(.caption.weight(isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? .primary : .secondary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(KCStyle.accent.opacity(colorScheme == .dark ? 0.22 : 0.14))
                                    .overlay(
                                        Capsule().strokeBorder(KCStyle.accent.opacity(0.55), lineWidth: 1)
                                    )
                            } else if isHovered {
                                Capsule().fill(Color.primary.opacity(0.07))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .disabled(store.busy.contains("strategy"))
                    .onHover { over in
                        hoveredStrategy = over ? strategy : (hoveredStrategy == strategy ? nil : hoveredStrategy)
                    }
                    .popover(isPresented: Binding(
                        get: { confirmingStrategy == strategy },
                        set: { if !$0 { confirmingStrategy = nil } }
                    ), arrowEdge: .top) {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack(spacing: 7) {
                                Image(systemName: strategy.symbol)
                                    .foregroundStyle(KCStyle.accent)
                                Text(L("Switch to \(strategy.localizedName)?", "切换到「\(strategy.localizedName)」？"))
                                    .font(.callout.weight(.semibold))
                            }
                            Text(strategy.localizedSummary)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                            HStack {
                                Spacer()
                                Button(L("Cancel", "取消")) { confirmingStrategy = nil }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                Button(L("Switch Mode", "确认切换")) {
                                    store.setStrategy(strategy)
                                    confirmingStrategy = nil
                                }
                                .buttonStyle(.borderedProminent)
                                .tint(KCStyle.accent)
                                .controlSize(.small)
                            }
                        }
                        .padding(14)
                        .frame(width: 260)
                    }
                }
            }
            .padding(3)
            .background(
                Capsule().fill(Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.045))
            )

            Divider().frame(height: 16)

            // Right: Visually distinct thermal policy chip
            if let thermal = store.temperatureMode {
                let tint: Color = thermal == .power ? Color.orange : Color.cyan
                Button {
                    store.setTemperature(thermal == .power ? .temperature : .power)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: thermal.symbol)
                            .font(.system(size: 10.5, weight: .semibold))
                        Text(thermal.localizedName)
                            .font(.caption2.weight(.semibold))
                    }
                    .foregroundStyle(tint)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(tint.opacity(0.12))
                            .overlay(Capsule().strokeBorder(tint.opacity(0.28), lineWidth: 0.75))
                    )
                }
                .buttonStyle(.plain)
                .disabled(store.busy.contains("temperature"))
                .onHover { hoveredThermal = $0 }
                .help(thermal.localizedDetail)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
        .overlay(alignment: .top) {
            if confirmingStrategy == nil, let hovered = hoveredStrategy {
                dockHoverBubble(
                    symbol: hovered.symbol,
                    tint: KCStyle.accent,
                    title: hovered.localizedName,
                    badge: hovered.needsConfirmation ? L("Reconnects", "断电重连") : nil,
                    detail: hovered.localizedSummary
                )
            } else if confirmingStrategy == nil, hoveredThermal, let thermal = store.temperatureMode {
                dockHoverBubble(
                    symbol: thermal.symbol,
                    tint: thermal == .power ? Color.orange : Color.cyan,
                    title: thermal.localizedName,
                    badge: nil,
                    detail: thermal.localizedDetail
                )
            }
        }
        .animation(.spring(response: 0.24, dampingFraction: 0.82), value: currentStrategy)
        .animation(.easeOut(duration: 0.14), value: hoveredStrategy)
        .animation(.easeOut(duration: 0.14), value: hoveredThermal)
    }

    private func dockHoverBubble(
        symbol: String,
        tint: Color,
        title: String,
        badge: String?,
        detail: String
    ) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(tint)
                .padding(.top, 1.5)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    if let badge {
                        Text(badge)
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(KCStyle.caution)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Capsule().fill(KCStyle.caution.opacity(0.15)))
                    }
                }
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: 340, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
        )
        .shadow(color: .black.opacity(0.20), radius: 12, y: 4)
        .offset(y: -58)
        .allowsHitTesting(false)
        .transition(.opacity.combined(with: .offset(y: 4)))
    }

    private func compactLabel(for strategy: ChargingStrategy) -> String {
        if Locale.kcPrefersChinese { return strategy.localizedName }
        switch strategy {
        case .usbA: return "Low-Draw"
        default: return strategy.localizedName
        }
    }
}
