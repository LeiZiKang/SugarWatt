import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI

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
                Picker("Menu Bar Display", selection: $visibility.menuDisplay) {
                    Text("Mac Power Capsule").tag(AppVisibility.MenuDisplay.mac)
                    Text("Desk Charger Wattage").tag(AppVisibility.MenuDisplay.charger)
                }
                .disabled(!visibility.showInMenuBar)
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
