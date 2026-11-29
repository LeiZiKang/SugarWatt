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
                    Text(String(localized: "Switch to \(strategy.localizedName)?"))
                        .font(.headline)
                }
                Text(strategy.localizedSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    Spacer()
                    Button(String(localized: "Cancel")) {
                        confirmingStrategy = nil
                    }
                    .controlSize(.small)
                    Button(String(localized: "Switch Mode")) {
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

    // Colors, badges and warnings are shared with iOS (KangChargeUI/Controls/ChargingStrategy+UI.swift).
    func strategyAccent(_ strategy: ChargingStrategy) -> Color { strategy.accentColor }
    func strategySpecBadge(_ strategy: ChargingStrategy) -> String { strategy.specBadge(budget: budget) }
    func strategyWarning(_ strategy: ChargingStrategy) -> String? { strategy.warningHint }

    // MARK: - Compact Single-Row Thermal Policy Strip

    func thermalAccent(_ mode: TemperatureMode) -> Color { mode.accentColor }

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
                Text(String(localized: "Thermal Policy"))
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
