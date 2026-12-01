import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - Inline Controls Canvas (v2.1 Tactile Hardware Deck)

enum AllocationPreset: String, CaseIterable, Identifiable {
    case laptop
    case even
    case trio

    var id: String { rawValue }

    var title: String {
        switch self {
        case .laptop: return String(localized: "Laptop Priority")
        case .even: return String(localized: "Split Evenly")
        case .trio: return String(localized: "Desk Trio")
        }
    }

    var symbol: String {
        switch self {
        case .laptop: return "laptopcomputer"
        case .even: return "equal.circle"
        case .trio: return "rectangle.3.group"
        }
    }

    var tip: String {
        switch self {
        case .laptop: return String(localized: "Dedicates 100 W to C1 for MacBook fast charging, sharing the remaining 60 W with other ports.")
        case .even: return String(localized: "Divides the full 160 W budget equally (32 W each) across all 5 ports.")
        case .trio: return String(localized: "Optimized for 3-device desks: 65 W (C1) + 45 W (C2) + 32 W (C3/C4), leaving unused ports off.")
        }
    }
}

struct ControlsCanvas: View {
    var showBrightnessPreview: Bool = true

    @EnvironmentObject var store: ChargerStore
    @Environment(\.colorScheme) var colorScheme
    @State var confirmingStrategy: ChargingStrategy?
    @State var allocationValues: [Int: Double] = [:]
    @State var initialAllocationValues: [Int: Double] = [:]
    @State var appliedPreset: AllocationPreset? = .even
    @State var draftPreset: AllocationPreset? = .even
    @State var hoveredPreset: AllocationPreset?
    @State var hoveredPriority: StatusDisplayMode?
    @State var hoveredIdle: IdleDisplay?

    var allocationTotal: Double { allocationValues.values.reduce(0, +) }
    var budget: Double { store.maxPower }
    var overBudget: Bool { allocationTotal > budget }

    var cardSurface: Color {
        colorScheme == .dark ? Color.white.opacity(0.045) : Color.black.opacity(0.03)
    }

    var cardBorder: Color {
        colorScheme == .dark ? Color.white.opacity(0.09) : Color.black.opacity(0.08)
    }

    let primaryStrategies: [ChargingStrategy] = [.fast, .slow, .highPerformance]
    let specialStrategies: [ChargingStrategy] = [.usbA, .singlePort]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                headerSection

                // 1. Tactile 5-Card Charging Mode Deck (3 + 2 Bento Grid)
                VStack(alignment: .leading, spacing: 11) {
                    HStack {
                        Text(String(localized: "Charging Mode"))
                            .font(.headline)
                        LastModeHintButton()
                        Spacer()
                        if store.busy.contains("strategy") {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.mini)
                                Text(String(localized: "Applying…"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        HStack(spacing: 10) {
                            ForEach(primaryStrategies) { strategy in
                                strategyCard(for: strategy)
                            }
                        }
                        HStack(spacing: 10) {
                            ForEach(specialStrategies) { strategy in
                                strategyCard(for: strategy)
                            }
                        }
                    }
                    .disabled(store.busy.contains("strategy"))
                }

                // 2. Compact Single-Row Thermal Policy Strip (zero wasted vertical space)
                compactThermalBar

                // 3. Full-Width Status Display Card (Industrial Brightness Slider + Optional OLED Preview + Hover Tips)
                statusDisplayCard

                // 4. Temporary Power Allocation with Live Stacked Budget Bar & Quick Presets
                powerAllocationCard
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 36)
            .frame(maxWidth: 1280, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
        .onAppear {
            if allocationValues.isEmpty {
                distributeEvenly()
                initialAllocationValues = allocationValues
                appliedPreset = .even
                draftPreset = .even
            }
        }
    }

    // MARK: - Header

    var headerSection: some View {
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(String(localized: "Controls"))
                    .font(.system(size: 28, weight: .bold))
                Text(String(localized: "Charging strategy, thermal policy, status display, and temporary wattage caps."))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            HStack(spacing: 7) {
                Circle()
                    .fill(store.totalPower > 0.5 ? Color.green : Color.secondary.opacity(0.5))
                    .frame(width: 7, height: 7)
                Text(String(format: "%.1f W", store.totalPower))
                    .monospacedDigit()
                    .fontWeight(.semibold)
                if let strategy = store.lastStrategy {
                    Text("·").foregroundStyle(.tertiary)
                    Text(strategy.localizedName)
                        .foregroundStyle(.secondary)
                }
                if let thermal = store.temperatureMode {
                    Text("·").foregroundStyle(.tertiary)
                    Text(thermal.localizedName)
                        .foregroundStyle(thermalAccent(thermal))
                }
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(cardSurface)
                    .overlay(Capsule().strokeBorder(cardBorder, lineWidth: 1))
            )
        }
    }

}
// MARK: - Xcode Live Previews (Compare With vs Without OLED Brightness Preview)

#Preview("1. Controls · With OLED Preview") {
    ControlsCanvas(showBrightnessPreview: true)
        .environmentObject(ChargerStore(previewDemo: true))
        .frame(width: 960, height: 860)
        .preferredColorScheme(.dark)
}

#Preview("2. Controls · Clean (No OLED Preview)") {
    ControlsCanvas(showBrightnessPreview: false)
        .environmentObject(ChargerStore(previewDemo: true))
        .frame(width: 960, height: 860)
        .preferredColorScheme(.dark)
}

#Preview("3. Controls · Light Mode") {
    ControlsCanvas(showBrightnessPreview: true)
        .environmentObject(ChargerStore(previewDemo: true))
        .frame(width: 960, height: 860)
        .preferredColorScheme(.light)
}
