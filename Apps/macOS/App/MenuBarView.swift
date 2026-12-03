import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

struct MenuBarPanel: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.openWindow) private var openWindow
    var onOpenMainWindow: (() -> Void)? = nil

    var body: some View {
        if store.isConfigured {
            connectedPanel
        } else {
            setupPrompt
        }
    }

    private var setupPrompt: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "bolt.circle.fill")
                    .font(.title2)
                    .foregroundStyle(KCStyle.accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SugarWatt")
                        .font(.headline)
                    Text(String(localized: "Not connected yet"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Text(String(localized: "Open the main window and paste your CANDYSIGN MCP address to get started."))
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Button(String(localized: "Set Up")) {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                Spacer()
                Button(String(localized: "Quit")) { NSApp.terminate(nil) }
                    .controlSize(.small)
            }
        }
        .padding(16)
        .frame(width: 290)
    }

    private var connectedPanel: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        StatusDot(connection: store.connection)
                        Text(store.deviceName)
                            .font(.headline)
                            .lineLimit(1)
                    }
                    Text(String(localized: "\(store.snapshot?.chargingCount ?? 0) charging · Today \(KCFormat.energy(wattHours: store.energySummary.todayWattHours))"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                }
                Spacer()
                HStack(alignment: .firstTextBaseline, spacing: 2) {
                    Text(KCFormat.watts(store.totalPower))
                        .font(.system(size: 28, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText(value: store.totalPower))
                    Text("W")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                }
            }

            KCLoadBar(
                fraction: store.maxPower > 0 ? store.totalPower / store.maxPower : 0,
                color: KCStyle.accent,
                height: 5
            )

            Divider()

            // Ports
            VStack(spacing: 6) {
                ForEach(store.ports) { port in
                    HStack(spacing: 8) {
                        KCPortBadge(port: port, size: 22)
                        Text(port.deviceName ?? (port.isCharging ? (KCFormat.protocolTag(port.protocolName) ?? KCFormat.portDisplayName(port)) : KCFormat.portDisplayName(port)))
                            .font(.callout)
                            .foregroundStyle(port.isCharging ? .primary : .secondary)
                            .lineLimit(1)
                        Spacer(minLength: 4)
                        Text(port.isCharging ? "\(KCFormat.watts(port.power)) W" : "—")
                            .font(.callout.weight(.medium))
                            .monospacedDigit()
                            .foregroundStyle(port.isCharging ? .primary : .secondary)
                        if port.isCharging {
                            PortSwitch(isOn: Binding(
                                get: { true },
                                set: { if !$0 { store.setPort(port.index, on: false) } }
                            ), style: .control(scale: 0.88))
                            .disabled(store.busy.contains("port-\(port.index)"))
                        } else {
                            Button(String(localized: "Idle")) {
                                store.setPort(port.index, on: true)
                            }
                            .font(.caption2.weight(.medium))
                            .foregroundStyle(.tertiary)
                            .buttonStyle(.plain)
                            .frame(width: 30, alignment: .trailing)
                            .disabled(store.busy.contains("port-\(port.index)"))
                        }
                    }
                }
            }

            Divider()

            // Quick modes
            HStack(spacing: 6) {
                ForEach([ChargingStrategy.fast, .slow, .highPerformance]) { strategy in
                    let selected = store.lastStrategy == strategy
                    Button {
                        store.setStrategy(strategy)
                    } label: {
                        Text(strategy.localizedName)
                            .font(.caption.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 5)
                            .background(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(selected ? KCStyle.accent.opacity(0.16) : Color.primary.opacity(0.05))
                            )
                            .foregroundStyle(selected ? KCStyle.accent : .primary)
                    }
                    .buttonStyle(.plain)
                    .disabled(store.busy.contains("strategy"))
                }
            }

            Divider()

            // Footer actions
            HStack(spacing: 8) {
                Button(String(localized: "Open SugarWatt")) {
                    openMainWindow()
                }
                .buttonStyle(.borderedProminent)
                .tint(KCStyle.accent)
                .controlSize(.small)

                Spacer()

                Button {
                    Task { await store.refreshAll() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Refresh"))

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Image(systemName: "power")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .frame(width: 24, height: 24)
                }
                .buttonStyle(.plain)
                .help(String(localized: "Quit SugarWatt"))
            }

            if let toast = store.toast {
                Text(toast.message)
                    .font(.caption)
                    .foregroundStyle(toast.isError ? KCStyle.hot : .secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(14)
        .frame(width: 320)
    }

    private func openMainWindow() {
        if let onOpenMainWindow {
            onOpenMainWindow()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            openWindow(id: "main")
        }
    }
}

// MARK: - Native macOS Settings

struct SettingsView: View {
    @EnvironmentObject private var store: ChargerStore
    @EnvironmentObject private var visibility: AppVisibility
    @EnvironmentObject private var updater: UpdateChecker
    @State private var confirmDisconnect = false
    @State private var confirmResetEnergy = false
    @State private var showChangelog = false
    @State private var iCloudSync = AppConfig.iCloudEnergySyncEnabled
    @State private var chargeAlerts = ChargeCompleteAlerts.shared.isEnabled

    var body: some View {
        TabView {
            generalTab
                .tabItem { Label(String(localized: "General"), systemImage: "gearshape") }

            connectionTab
                .tabItem { Label(String(localized: "Connection"), systemImage: "bolt.horizontal") }

            aboutTab
                .tabItem { Label(String(localized: "About"), systemImage: "info.circle") }
        }
        .frame(width: 480, height: 440)
        .sheet(isPresented: $showChangelog) {
            VStack(spacing: 0) {
                HStack {
                    Text(String(localized: "What's New"))
                        .font(.headline)
                    Spacer()
                    Button(String(localized: "Done")) { showChangelog = false }
                        .keyboardShortcut(.cancelAction)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                Divider()
                ChangelogView(platform: .macOS)
            }
            .frame(width: 500, height: 480)
        }
    }

    private var generalTab: some View {
        Form {
            Section(String(localized: "App Presence")) {
                Toggle(String(localized: "Keep in Dock"), isOn: $visibility.showInDock)
                    .disabled(!visibility.showInMenuBar)
                Toggle(String(localized: "Show in Menu Bar"), isOn: $visibility.showInMenuBar)
                    .disabled(!visibility.showInDock)
                Toggle(isOn: $visibility.showFloatingPill) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Floating power pill"))
                        Text(String(localized: "Shows watts and the current mode at the top of the screen. Click it to open SugarWatt, drag to move."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(String(localized: "At least one of Dock or Menu Bar stays enabled so you can always reach SugarWatt. Closing the window keeps recording in the background. Recording pauses while your Mac sleeps and resumes when it wakes."))
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Section(String(localized: "Notifications")) {
                Toggle(isOn: Binding(
                    get: { chargeAlerts },
                    set: { value in
                        chargeAlerts = value
                        Task {
                            if value {
                                chargeAlerts = await ChargeCompleteAlerts.shared.enable()
                            } else {
                                ChargeCompleteAlerts.shared.isEnabled = false
                            }
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(String(localized: "Notify when a device is charged"))
                        Text(String(localized: "Alerts when a port drops to a trickle after charging, for example when your iPhone is full. Needs notification permission."))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section {
                KCPowerGaugeStylePicker { _ in WidgetCenter.shared.reloadAllTimelines() }
            } header: {
                Text(String(localized: "Power Gauge Style"))
            } footer: {
                Text(String(localized: "Used on the Overview and in desktop widgets."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(String(localized: "Daily Energy History")) {
                Toggle(String(localized: "Sync daily energy via iCloud"), isOn: Binding(
                    get: { iCloudSync },
                    set: { newValue in
                        iCloudSync = newValue
                        AppConfig.iCloudEnergySyncEnabled = newValue
                        if newValue {
                            EnergyLedger.shared.pullFromCloud()
                            EnergyLedger.shared.pushToCloudNow()
                        }
                    }
                ))
                if !EnergyLedger.shared.isCloudAvailable {
                    Text(String(localized: "Local-only in this unsigned/personal build. Signed builds with iCloud KVS enabled sync automatically with SugarWatt for iOS."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                Button(String(localized: "Clear Energy History…"), role: .destructive) {
                    confirmResetEnergy = true
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(String(localized: "Clear daily energy history?"), isPresented: $confirmResetEnergy) {
            Button(String(localized: "Clear History"), role: .destructive) { store.resetEnergyHistory() }
            Button(String(localized: "Cancel"), role: .cancel) {}
        }
    }

    private var connectionTab: some View {
        Form {
            Section(String(localized: "Charger MCP Endpoint")) {
                ConnectionForm(submitTitle: String(localized: "Save & Reconnect"))
            }

            Section {
                HStack {
                    Text(String(localized: "Stored locally on this Mac only."))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(String(localized: "Disconnect…"), role: .destructive) {
                        confirmDisconnect = true
                    }
                    .disabled(!store.isConfigured)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(String(localized: "Disconnect this charger?"), isPresented: $confirmDisconnect) {
            Button(String(localized: "Disconnect & Clear"), role: .destructive) { store.disconnect() }
            Button(String(localized: "Cancel"), role: .cancel) {}
        } message: {
            Text(String(localized: "Removes the saved MCP URL and cached readings from this Mac."))
        }
    }

    private var aboutTab: some View {
        Form {
            Section(String(localized: "Version & Release Notes")) {
                LabeledContent(String(localized: "Current Version"), value: AppMetadataStore.formattedAppVersion(fallback: updater.currentVersion))

                HStack {
                    Button {
                        showChangelog = true
                    } label: {
                        Label(String(localized: "What's New…"), systemImage: "sparkles")
                    }
                    Spacer()
                }

                #if !APP_STORE
                if !UpdateChecker.isAppStoreSigned {
                    Toggle(String(localized: "Automatically check for updates"), isOn: $updater.autoCheckEnabled)

                    HStack {
                        Button(String(localized: "Check Now")) {
                            Task { await updater.checkNow(silent: false) }
                        }
                        .disabled(updater.status == .checking)

                        Spacer()

                        switch updater.status {
                        case .idle:
                            EmptyView()
                        case .checking:
                            ProgressView().controlSize(.small)
                        case .upToDate:
                            Label(String(localized: "Up to date"), systemImage: "checkmark.circle.fill")
                                .font(.caption)
                                .foregroundStyle(KCStyle.charging)
                        case .available(let version, let url, _):
                            Link(String(localized: "Download v\(version)"), destination: url)
                                .font(.caption.weight(.semibold))
                        case .failed:
                            Text(String(localized: "Couldn't reach GitHub"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                #endif
            }

            Section {
                ForEach(AppMetadataStore.current.links) { link in
                    Link(destination: link.url) {
                        Label(link.localizedTitle, systemImage: link.symbol)
                    }
                }
                LabeledContent(String(localized: "License"), value: AppMetadataStore.current.license)
            } header: {
                Text(String(localized: "Open Source"))
            } footer: {
                Text(AppMetadataStore.current.localizedDisclaimer)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}
