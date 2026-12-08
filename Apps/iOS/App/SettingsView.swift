import SwiftUI
import AppIntents
import WidgetKit
import KangChargeCore
import KangChargeUI

struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @AppStorage("kc.desk.keepAwake") private var deskKeepAwake = true
    @AppStorage("kc.desk.oledBlack") private var deskOLED = true
    @AppStorage(LiveActivityController.enabledKey) private var liveActivity = true
    @AppStorage(KCLiveActivityStyle.storageKey, store: AppConfig.defaults)
    private var liveActivityStyle: KCLiveActivityStyle = KCLiveActivityStyle.defaultStyle
    @State private var iCloudSync = AppConfig.iCloudEnergySyncEnabled
    @State private var chargeAlerts = ChargeCompleteAlerts.shared.isEnabled
    @State private var disconnecting = false
    @State private var clearingEnergy = false

    private var nickname: Binding<String> {
        Binding(get: { AppConfig.customDeviceName ?? "" }, set: { model.rename($0) })
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Device") {
                    TextField("Device nickname", text: nickname)
                    LabeledContent("Model", value: SnapshotStore.loadFacts()?.localizedName ?? model.snapshot?.modelName ?? "—")
                    LabeledContent("Connection", value: ChargerSource.isDemo ? String(localized: "Sample data") : (AppConfig.serverURL?.host ?? "—"))
                    NavigationLink {
                        HardwareInfoView()
                    } label: {
                        Label("Hardware", systemImage: "cpu")
                    }
                    Button("Disconnect", role: .destructive) { disconnecting = true }
                        .disabled(!model.busyPorts.isEmpty || model.controlling)
                }

                Section {
                    KCPowerGaugeStylePicker { _ in WidgetCenter.shared.reloadAllTimelines() }
                        .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
                } header: {
                    Text("Power Gauge Style")
                } footer: {
                    Text("Used on the Overview and in Home Screen widgets.")
                }

                Section {
                    Toggle("StandBy Mode (Keep Screen Awake)", isOn: $deskKeepAwake)
                    Toggle("Pure Black OLED Theme", isOn: $deskOLED)
                } header: {
                    Text("Landscape Desk Dashboard")
                } footer: {
                    Text("Rotate your iPhone sideways to turn it into an always-on charging dashboard. Enable StandBy Mode to keep the display awake while docked.")
                }

                Section {
                    Toggle("Charging Live Activity", isOn: $liveActivity)
                        .onChange(of: liveActivity) { _, on in
                            if !on { LiveActivityController.shared.endAll() }
                        }
                    if liveActivity {
                        Picker("Lock Screen Style", selection: $liveActivityStyle) {
                            ForEach(KCLiveActivityStyle.allCases) { Text($0.title).tag($0) }
                        }
                        .onChange(of: liveActivityStyle) { _, _ in
                            LiveActivityController.shared.redrawOnNextPoll()
                        }
                    }
                } footer: {
                    Text("Shows live watts on the Lock Screen and in the Dynamic Island while devices charge, and full screen in StandBy. Updates while SugarWatt is open or refreshing in the background.")
                }

                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Default name: SugarWatt")
                            .font(.subheadline.weight(.semibold))
                        Text("Try saying “Hey Siri, switch SugarWatt to Smart mode” or “Hey Siri, refresh SugarWatt”.")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 2)
                    ShortcutsLink()
                        .shortcutsLinkStyle(.automaticOutline)
                } header: {
                    Text("Siri & Shortcuts")
                } footer: {
                    Text("Want your own name, like “Desk Charger”? In Shortcuts, tap + to create a new shortcut, add a SugarWatt action (for example Set Mode), then rename the shortcut. Say its name to Siri to run it.")
                }

                Section {
                    Toggle("Notify when a device is charged", isOn: Binding(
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
                    ))
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Alerts when a port drops to a trickle after charging, for example when your iPhone is full. Works while SugarWatt is open or refreshing in the background.")
                }

                Section {
                    Toggle("Sync daily energy via iCloud", isOn: Binding(
                        get: { iCloudSync },
                        set: { value in
                            iCloudSync = value
                            AppConfig.iCloudEnergySyncEnabled = value
                            if value {
                                EnergyLedger.shared.pullFromCloud()
                                EnergyLedger.shared.pushToCloudNow()
                            }
                            WatchSync.shared.push()
                        }
                    ))
                    Button("Clear Energy History", role: .destructive) { clearingEnergy = true }
                } header: {
                    Text("Daily Energy")
                } footer: {
                    Text("Keeps daily charging energy and the last charging mode you chose in step across your Mac, iPhone, and Apple Watch, using your private iCloud Key-Value Store.")
                }

                Section {
                    LabeledContent("Version", value: AppMetadataStore.formattedAppVersion(fallback: "1.2.0"))
                    NavigationLink {
                        ChangelogView(platform: .iOS)
                    } label: {
                        Label(Locale.kcPrefersChinese ? "更新日志" : "What's New", systemImage: "sparkles")
                    }
                    ForEach(AppMetadataStore.current.links) { link in
                        Link(destination: link.url) {
                            Label(link.localizedTitle, systemImage: link.symbol)
                        }
                    }
                    Text("\(AppMetadataStore.current.license) License · Free on App Store")
                } header: {
                    Text("About")
                } footer: {
                    Text(AppMetadataStore.current.localizedDisclaimer)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .confirmationDialog("Disconnect this charger?", isPresented: $disconnecting, titleVisibility: .visible) {
                Button("Disconnect", role: .destructive) {
                    Task { await model.disconnect(); dismiss() }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The saved address and charger data will be removed from this iPhone.")
            }
            .confirmationDialog("Clear daily energy history?", isPresented: $clearingEnergy, titleVisibility: .visible) {
                Button("Clear History", role: .destructive) { model.resetEnergyHistory() }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
}
