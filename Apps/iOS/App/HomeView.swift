import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

struct HomeView: View {
    @EnvironmentObject var model: AppModel
    @Environment(\.colorScheme) var colorScheme
    @StateObject var layout = HomeLayoutStore()
    @State var settings = false
    @State var customizing = false
    @State var editingBoard = false
    @State var detail: PortSnapshot?
    @State var pendingOff: PortSnapshot?
    @AppStorage("sugarwatt.ios.dismissedHomeTip") var dismissedHomeTip = false

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height && geo.size.width >= 500
            Group {
                if isLandscape {
                    LandscapeDashboardView()
                } else {
                    portraitContent
                }
            }
            .animation(.easeInOut(duration: 0.22), value: isLandscape)
        }
    }

    var portraitContent: some View {
        NavigationStack {
            ScrollView {
                if let snapshot = model.snapshot {
                    VStack(alignment: .leading, spacing: 14) {
                        if !dismissedHomeTip && !editingBoard {
                            HStack(alignment: .top, spacing: 10) {
                                Image(systemName: "sparkles")
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(KCStyle.accent)
                                    .padding(.top, 1)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text("Customize Your Charger Desk")
                                        .font(.caption.weight(.bold))
                                    Text("Tap + to browse the Widget Store, tap ••• for Device & Settings, or long-press any widget to jiggle & drag.")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer(minLength: 4)
                                Button {
                                    withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
                                        dismissedHomeTip = true
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.caption2.weight(.bold))
                                        .foregroundStyle(.tertiary)
                                        .padding(4)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(KCStyle.accent.opacity(colorScheme == .dark ? 0.12 : 0.08))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(KCStyle.accent.opacity(0.28), lineWidth: 1)
                                    )
                            )
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }

                        WidgetBoardCanvas(
                            layout: layout,
                            isEditing: $editingBoard,
                            showingGallery: $customizing,
                            snapshot: snapshot,
                            onSelectPort: { detail = $0 },
                            onRequestTurnOff: { pendingOff = $0 }
                        )

                        if !editingBoard {
                            Text("Long-press any widget to jiggle & rearrange, or rotate sideways for StandBy Desk Dashboard.")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 4)
                        }
                    }
                    .padding(16)
                } else {
                    VStack {
                        if let error = model.lastError {
                            ContentUnavailableView {
                                Label("Charger Offline", systemImage: "wifi.exclamationmark")
                            } description: {
                                Text(error)
                            } actions: {
                                Button("Try Again") { Task { await model.refresh() } }
                            }
                        } else {
                            ProgressView("Loading charger…")
                        }
                    }
                    .padding(.top, 80)
                }
            }
            .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
            .navigationTitle(model.snapshot?.deviceName ?? AppConfig.deviceName)
            .toolbar {
                if editingBoard {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            customizing = true
                        } label: {
                            Label("Widget Store", systemImage: "plus")
                                .fontWeight(.semibold)
                        }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Done") {
                            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                editingBoard = false
                            }
                        }
                        .fontWeight(.semibold)
                    }
                } else {
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            customizing = true
                        } label: {
                            Image(systemName: "plus")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(KCStyle.accent)
                                .frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                                .overlay(Circle().strokeBorder(KCStyle.accent.opacity(0.32), lineWidth: 1))
                        }
                        .accessibilityLabel("Open Widget Store")

                        Menu {
                            Section("Widgets") {
                                Button {
                                    customizing = true
                                } label: {
                                    Label("Widget Store", systemImage: "plus.square.on.square")
                                }
                                Button {
                                    UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
                                        editingBoard = true
                                    }
                                } label: {
                                    Label("Rearrange & Resize", systemImage: "square.grid.2x2")
                                }
                            }
                            Section("Charger") {
                                Button {
                                    settings = true
                                } label: {
                                    Label("Device & Settings", systemImage: "gearshape")
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis")
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(.primary)
                                .frame(width: 32, height: 32)
                                .background(.ultraThinMaterial, in: Circle())
                                .overlay(Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
                        }
                        .accessibilityLabel("More Options & Settings")
                    }
                }
            }
            .refreshable { await model.refresh() }
            .sheet(isPresented: $customizing) {
                WidgetStoreSheetPrototype(layout: layout, snapshot: model.snapshot ?? KCDemo.snapshot())
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $settings) {
                SettingsView()
                    .environmentObject(model)
            }
            .sheet(item: $detail) { port in
                PortDetailView(port: port)
                    .environmentObject(model)
                    .presentationDetents([.medium, .large])
                    .presentationBackground(Color(.systemGroupedBackground))
            }
            .confirmationDialog(
                "Turn off \(pendingOff?.name ?? "")?",
                isPresented: Binding(get: { pendingOff != nil }, set: { if !$0 { pendingOff = nil } }),
                titleVisibility: .visible
            ) {
                if let port = pendingOff {
                    Button("Turn Off", role: .destructive) {
                        Task { await model.setPort(port.index, on: false) }
                        pendingOff = nil
                    }
                }
                Button("Cancel", role: .cancel) { pendingOff = nil }
            } message: {
                Text("\(pendingOff?.deviceName ?? String(localized: "The connected device")) will stop charging.")
            }
            .overlay(alignment: .bottom) {
                if let toast = model.toast {
                    Text(toast)
                        .font(.callout)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                        .padding()
                        .accessibilityAddTraits(.updatesFrequently)
                        .allowsHitTesting(false)
                }
            }
        }
    }

    @ViewBuilder
    func moduleSection(_ module: HomeModule, snapshot: ChargerSnapshot) -> some View {
        switch module {
        case .powerRing, .todayEnergy:
            EmptyView()
        case .hero:
            Section {
                hero(snapshot)
            }
        case .ports:
            Section {
                ForEach(snapshot.ports) { port in
                    portRow(port)
                }
            } header: {
                Text("Ports")
            }
        case .heatmap:
            Section {
                EnergyHeatmapView(
                    summary: model.energySummary,
                    tint: KCStyle.charging,
                    cellSpacing: 3.5,
                    cornerRadius: 3,
                    interactive: true,
                    showLegend: true,
                    showHeader: true,
                    showAxisLabels: true
                )
                .padding(.vertical, 6)

                NavigationLink {
                    EnergyAnalyticsView()
                        .environmentObject(model)
                } label: {
                    HStack {
                        Label("Energy Insights & Charts", systemImage: "chart.pie.fill")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text(KCFormat.energy(wattHours: model.energySummary.totalWattHours))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
            } header: {
                HStack {
                    Text("Daily Energy")
                    Spacer()
                    if EnergyLedger.shared.isCloudAvailable && AppConfig.iCloudEnergySyncEnabled {
                        Label("iCloud", systemImage: "icloud")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        case .equivalents:
            Section {
                EnergyEquivalentsCard(totalWattHours: model.energySummary.totalWattHours)
                    .padding(.vertical, 4)
            }
        case .portDonut:
            Section {
                PortEnergyDonutChart(shares: model.energyAnalytics.portShares)
                    .padding(.vertical, 4)
            }
        case .rhythm:
            Section {
                EnergyTimePatternChart(analytics: model.energyAnalytics)
                    .padding(.vertical, 4)
            }
        case .controls:
            Section("Charging") {
                NavigationLink { ModePickerView() } label: {
                    LabeledContent("Mode", value: model.strategy?.localizedName ?? String(localized: "Not set"))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text("Thermal").font(.subheadline)
                    Picker("Thermal", selection: Binding(
                        get: { model.thermal },
                        set: { value in Task { await model.setThermal(value) } }
                    )) {
                        ForEach(TemperatureMode.allCases) { Text($0.localizedName).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .disabled(model.controlling)
                }
                .padding(.vertical, 2)
            }
        }
    }

}
