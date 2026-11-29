import SwiftUI
import UIKit
import KangChargeCore
import KangChargeUI

/// Controls tab (mirrors the Mac Controls page): charging mode and thermal policy.
struct ControlsPage: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var pending: ChargingStrategy?

    static let featured: [ChargingStrategy] = [.fast, .slow, .highPerformance]

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                modeCard
                thermalCard
                displayCard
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

    private var modeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Charging Mode", systemImage: "bolt.fill")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if model.controlling { ProgressView().controlSize(.small) }
            }
            HStack(spacing: 8) {
                ForEach(Self.featured) { option in
                    modeButton(option)
                }
            }
            Text(model.strategy?.localizedSummary ?? "")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            NavigationLink {
                ModePickerView()
            } label: {
                HStack {
                    Text("All Modes")
                    Spacer()
                    if let current = model.strategy, !Self.featured.contains(current) {
                        Text(current.localizedName).foregroundStyle(KCStyle.accent)
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .font(.subheadline.weight(.medium))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(14)
        .background(cardBackground)
    }

    private func modeButton(_ option: ChargingStrategy) -> some View {
        let isOn = option == model.strategy
        return Button {
            if option.needsConfirmation { pending = option } else { apply(option) }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: option.symbol)
                    .font(.system(size: 18, weight: .semibold))
                Text(option.localizedName)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isOn ? Color.white : Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(isOn ? AnyShapeStyle(KCStyle.accent) : AnyShapeStyle(Color.primary.opacity(0.06)))
            )
        }
        .buttonStyle(.plain)
        .disabled(model.controlling)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func apply(_ option: ChargingStrategy) {
        UISelectionFeedbackGenerator().selectionChanged()
        Task { await model.setStrategy(option) }
    }

    // MARK: Thermal policy

    private var thermalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Thermal Policy", systemImage: "thermometer.medium")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            Picker("Thermal Policy", selection: Binding(
                get: { model.thermal },
                set: { value in Task { await model.setThermal(value) } }
            )) {
                ForEach(TemperatureMode.allCases) { Text($0.localizedName).tag($0) }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .disabled(model.controlling)
        }
        .padding(14)
        .background(cardBackground)
    }

    // MARK: Status display (mirrors the Mac Controls "Status Display" card)

    /// Priority, idle screen and hourly chime only exist on extended-display models (CP02S family).
    private var supportsExtendedDisplay: Bool {
        SnapshotStore.loadFacts()?.supportsExtendedDisplay ?? (ChargerSource.isDemo || model.isPreviewDemo)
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
