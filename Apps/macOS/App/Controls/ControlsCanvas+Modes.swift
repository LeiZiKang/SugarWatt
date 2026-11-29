import SwiftUI
import KangChargeCore
import KangChargeUI

extension ControlsCanvas {
    // MARK: - Mode Deck Card (with inline Popover confirm that works in Xcode Previews)

    func strategyCard(for strategy: ChargingStrategy) -> some View {
        let selected = store.lastStrategy == strategy
        let accent = strategyAccent(strategy)

        return ChargingModeCard(
            strategy: strategy,
            accentColor: accent,
            specBadge: strategySpecBadge(strategy),
            warningHint: strategyWarning(strategy),
            isSelected: selected
        ) {
            if strategy.needsConfirmation && !selected {
                confirmingStrategy = strategy
            } else {
                withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                    store.setStrategy(strategy)
                }
            }
        }
        .popover(
            isPresented: Binding(
                get: { confirmingStrategy == strategy },
                set: { if !$0 && confirmingStrategy == strategy { confirmingStrategy = nil } }
            ),
            arrowEdge: .top
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    Image(systemName: strategy.symbol)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(accent)
                    Text(L("Switch to \(strategy.localizedName)?", "切换到「\(strategy.localizedName)」？"))
                        .font(.headline)
                }
                Text(strategy.localizedSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button(L("Cancel", "取消")) {
                        confirmingStrategy = nil
                    }
                    .controlSize(.small)
                    Button(L("Switch Mode", "确认切换")) {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) {
                            store.setStrategy(strategy)
                        }
                        confirmingStrategy = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(accent)
                    .controlSize(.small)
                }
            }
            .padding(14)
            .frame(width: 270)
        }
    }

    func strategyAccent(_ strategy: ChargingStrategy) -> Color {
        switch strategy {
        case .fast: return KCStyle.accent
        case .slow: return Color.indigo
        case .usbA: return Color.teal
        case .highPerformance: return Color.red
        case .singlePort: return Color.orange
        }
    }

    func strategySpecBadge(_ strategy: ChargingStrategy) -> String {
        switch strategy {
        case .fast: return L("Dynamic", "动态分配")
        case .slow: return L("Quiet · Cool", "静音低温")
        case .usbA: return L("C4 Low-Draw", "小电流")
        case .highPerformance: return L("Max \(Int(budget))W", "满载 \(Int(budget))W")
        case .singlePort: return L("C1 140W Solo", "C1 独享")
        }
    }

    func strategyWarning(_ strategy: ChargingStrategy) -> String? {
        switch strategy {
        case .usbA: return L("Ports reconnect briefly", "切换时端口会短时重连")
        case .singlePort: return L("Turns off other ports", "会关闭除 C1 外所有端口")
        default: return nil
        }
    }

    // MARK: - Compact Single-Row Thermal Policy Strip

    func thermalAccent(_ mode: TemperatureMode) -> Color {
        mode == .power ? KCStyle.accent : Color.cyan
    }

    var compactThermalBar: some View {
        let activeMode = store.temperatureMode ?? .power
        let tint = thermalAccent(activeMode)

        return HStack(spacing: 14) {
            Image(systemName: activeMode.symbol)
                .font(.callout.weight(.semibold))
                .foregroundStyle(tint)
                .frame(width: 30, height: 30)
                .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(L("Thermal Policy", "温控策略"))
                    .font(.callout.weight(.semibold))
                Text(activeMode.localizedDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            TactileSegmentedControl(
                options: TemperatureMode.allCases,
                selection: Binding(
                    get: { activeMode },
                    set: { store.setTemperature($0) }
                ),
                title: { $0.localizedName },
                symbol: { $0.symbol },
                accentColor: { thermalAccent($0) },
                tooltip: { $0.localizedDetail }
            )
            .frame(width: 248)
            .disabled(store.temperatureMode == nil || store.busy.contains("temperature"))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(tint.opacity(colorScheme == .dark ? 0.065 : 0.04))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .strokeBorder(tint.opacity(0.28), lineWidth: 1)
                )
        )
        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: activeMode)
    }
}
