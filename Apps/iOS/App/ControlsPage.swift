import SwiftUI
import UIKit
import KangChargeCore
import KangChargeUI

/// Controls tab (mirrors the Mac Controls page): charging mode and thermal policy.
struct ControlsPage: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var pending: ChargingStrategy?

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                modeCard
                thermalCard
                displaySection
            }
            .padding(16)
        }
        .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
        .task { await model.loadDisplayIfNeeded() }
        .refreshable {
            await model.refresh()
            await model.loadDisplayIfNeeded(force: true)
        }
        .alert(
            "Change charging mode?",
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })
        ) {
            Button("Apply") {
                if let pending { apply(pending) }
                pending = nil
            }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            Text(pending?.localizedSummary ?? "")
        }
    }

    // MARK: Charging mode

    /// Every mode is shown at once (no second-level picker), two per row.
    private var modeCard: some View {
        let modes = ChargingStrategy.allCases
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Charging Mode", systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                LastModeHintButton()
                    .font(.caption)
                Spacer()
                if model.controlling { ProgressView().controlSize(.small) }
            }
            VStack(spacing: 10) {
                ForEach(Array(stride(from: 0, to: modes.count, by: 2)), id: \.self) { start in
                    HStack(alignment: .top, spacing: 10) {
                        modeTile(modes[start])
                        if start + 1 < modes.count { modeTile(modes[start + 1]) }
                    }
                    .fixedSize(horizontal: false, vertical: true) // equal card heights per row
                }
            }
        }
        .padding(14)
        .background(cardBackground)
    }

    private var powerBudget: Double {
        SnapshotStore.loadFacts()?.maxPowerBudget ?? 160
    }

    private func modeTile(_ option: ChargingStrategy) -> some View {
        let isOn = option == model.strategy
        return ChargingModeCard(
            strategy: option,
            accentColor: option.accentColor,
            specBadge: option.specBadge(budget: powerBudget),
            warningHint: option.warningHint,
            isSelected: isOn,
            summaryLineLimit: nil
        ) {
            guard !isOn else { return }
            if option.needsConfirmation { pending = option } else { apply(option) }
        }
        .disabled(model.controlling)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func apply(_ option: ChargingStrategy) {
        UISelectionFeedbackGenerator().selectionChanged()
        Task { await model.setStrategy(option) }
    }

    // MARK: Thermal policy

    /// Both options with their explanation, like the Mac Controls page.
    private var thermalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Thermal Policy", systemImage: "thermometer.medium")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            HStack(alignment: .top, spacing: 10) {
                ForEach(TemperatureMode.allCases) { thermalTile($0) }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .background(cardBackground)
    }

    private func thermalTile(_ mode: TemperatureMode) -> some View {
        let isOn = mode == model.thermal
        let tint = mode.accentColor
        return Button {
            guard !isOn else { return }
            UISelectionFeedbackGenerator().selectionChanged()
            Task { await model.setThermal(mode) }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: mode.symbol)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(isOn ? Color.white : tint)
                        .frame(width: 30, height: 30)
                        .background(isOn ? tint : tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                    Spacer()
                    if isOn {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundStyle(tint)
                    }
                }
                Text(mode.localizedName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Text(mode.localizedDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(isOn ? tint.opacity(colorScheme == .dark ? 0.16 : 0.10) : Color.primary.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(isOn ? tint.opacity(0.85) : Color.primary.opacity(0.07), lineWidth: isOn ? 1.5 : 1)
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(model.controlling)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isOn ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Status display (mirrors the Mac Controls "Status Display" card)

    /// Priority, idle screen and hourly chime only exist on extended-display models (CP02S family).
    private var supportsExtendedDisplay: Bool {
        SnapshotStore.loadFacts()?.supportsExtendedDisplay ?? (ChargerSource.isDemo || model.isPreviewDemo)
    }

    /// Shows a Retry state instead of a spinner that never ends when loading fails.
    @ViewBuilder
    private var displaySection: some View {
        if model.display == nil, let message = model.displayError {
            VStack(alignment: .leading, spacing: 10) {
                Label("Status Display", systemImage: "display")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack(alignment: .center, spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 8)
                    Button("Retry") {
                        Task { await model.loadDisplayIfNeeded(force: true) }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
        } else {
            displayCard
        }
    }

    private var displayCard: some View {
        let level = DisplayLevel(rawValue: model.display?.level ?? "") ?? .medium
        let priority = StatusDisplayMode(rawValue: model.display?.displayMode ?? "") ?? .power
        let idle = IdleDisplay(rawValue: model.display?.idleDisplay ?? "") ?? .clock

        return VStack(alignment: .leading, spacing: 16) {
            HStack {
                Label("Status Display", systemImage: "display")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if model.display == nil { ProgressView().controlSize(.small) }
                Text(level.localizedName)
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(IndustrialBrightnessSlider.color(for: level).opacity(0.18), in: Capsule())
                    .foregroundStyle(IndustrialBrightnessSlider.color(for: level))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Brightness")
                    .font(.subheadline.weight(.medium))
                IndustrialBrightnessSlider(level: Binding(
                    get: { level },
                    set: { value in Task { await model.setDisplayLevel(value) } }
                ))
            }

            if supportsExtendedDisplay {
                Divider().opacity(0.45)

                VStack(alignment: .leading, spacing: 8) {
                    Text("Screen Priority")
                        .font(.subheadline.weight(.medium))
                    Picker("Screen Priority", selection: Binding(
                        get: { priority },
                        set: { value in Task { await model.setStatusDisplayMode(value) } }
                    )) {
                        ForEach(StatusDisplayMode.allCases) { Text($0.localizedName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    Text(priority == .animation
                         ? "Shows idle animations on the charger screen whenever possible."
                         : "Keeps live wattage and port readings front and center.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Idle Screen")
                        .font(.subheadline.weight(.medium))
                    HStack(spacing: 8) {
                        ForEach(IdleDisplay.allCases) { item in
                            IdleScreenTile(item: item, accentColor: Self.idleAccent(item), tip: item.localizedName,
                                           isSelected: idle == item) {
                                UISelectionFeedbackGenerator().selectionChanged()
                                Task { await model.setIdleDisplay(item) }
                            }
                        }
                    }
                }

                Divider().opacity(0.45)

                Toggle(isOn: Binding(
                    get: { model.display?.hourlyChime ?? false },
                    set: { value in Task { await model.setHourlyChime(value) } }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hourly Chime")
                            .font(.subheadline.weight(.medium))
                        Text("Plays a gentle tone on the charger at the top of every hour.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .tint(KCStyle.accent)
            }
        }
        .padding(14)
        .background(cardBackground)
        .disabled(model.display == nil)
        .opacity(model.display == nil ? 0.5 : 1)
        .animation(.spring(response: 0.26, dampingFraction: 0.86), value: model.display)
    }

    static func idleAccent(_ item: IdleDisplay) -> Color {
        switch item {
        case .meteor: return .indigo
        case .petals: return .pink
        case .life: return .mint
        case .clock: return .orange
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(KCStyle.cardBackground(for: colorScheme))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
    }
}

/// Hardware details (the Mac "Hardware" page). On iPhone it lives in Settings.
struct HardwareInfoView: View {
    @EnvironmentObject private var model: AppModel
    @State private var info: DeviceInfo?
    @State private var loading = true

    private var facts: MachineFacts? { SnapshotStore.loadFacts() }

    var body: some View {
        List {
            Section("Specifications") {
                row("Product", facts.map { "\($0.localizedBrand) \($0.localizedName)" })
                row("Family", facts?.productFamily)
                row("Model", info?.model)
                row("Serial (PSN)", info?.psn)
                row("Max Output", facts.map { "\(Int($0.maxPowerBudget)) W" })
            }
            Section("Firmware & Network") {
                row("Firmware", info?.appVersion)
                row("FPGA", info?.fpgaVersion)
                row("Wi-Fi", info?.ssid)
                row("Signal", info?.rssi.map { "\($0) dBm" })
                row("Channel", info?.channel.map(String.init))
            }
        }
        .navigationTitle("Hardware")
        .overlay {
            if loading && info == nil { ProgressView() }
        }
        .task { await load() }
        .refreshable { await load() }
    }

    private func row(_ title: LocalizedStringKey, _ value: String?) -> some View {
        LabeledContent(title) {
            Text(value?.isEmpty == false ? value! : "—")
                .textSelection(.enabled)
        }
    }

    private func load() async {
        defer { loading = false }
        if ChargerSource.isDemo {
            info = DeviceInfo(appVersion: "2.1.18", fpgaVersion: "0.2.19", model: "ultra", psn: "0000000000000000",
                              rssi: -42, ssid: "Home", channel: 6, bssid: nil)
            return
        }
        info = try? await ChargerAPI.current().deviceInfo()
    }
}
