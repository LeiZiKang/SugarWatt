import SwiftUI
import Charts
import UIKit
import KangChargeCore
import KangChargeUI

/// StandBy-inspired full-screen Desk Dashboard shown automatically when iPhone is rotated to landscape.
struct LandscapeDashboardView: View {
    enum RightPanelMode: String, CaseIterable {
        case ports
        case heatmap
        case widgets

        var next: RightPanelMode {
            switch self {
            case .ports: return .heatmap
            case .heatmap: return .widgets
            case .widgets: return .ports
            }
        }

        var icon: String {
            switch self {
            case .ports: return "calendar"
            case .heatmap: return "square.grid.2x2"
            case .widgets: return "list.bullet"
            }
        }
    }

    @EnvironmentObject var model: AppModel
    @StateObject var layout = HomeLayoutStore()
    @AppStorage("kc.desk.oledBlack") var oledBlack = true
    @AppStorage("kc.desk.keepAwake") var keepAwake = true
    @AppStorage("kc.desk.rightPanel") var rightPanelRaw = RightPanelMode.ports.rawValue
    @State var detail: PortSnapshot?
    @State var pendingOff: PortSnapshot?
    @State var editingBoard = false
    @State var showingGallery = false
    var overrideRightPanel: RightPanelMode?

    init(initialRightPanel: RightPanelMode? = nil) {
        self.overrideRightPanel = initialRightPanel
    }

    var rightPanel: RightPanelMode {
        overrideRightPanel ?? (RightPanelMode(rawValue: rightPanelRaw) ?? .ports)
    }

    var bgColor: Color {
        oledBlack ? Color.black : KCStyle.canvasBackground(for: .light)
    }

    var cardBg: Color {
        oledBlack ? Color(white: 0.085) : Color.white.opacity(0.82)
    }

    var borderStroke: Color {
        oledBlack ? Color.white.opacity(0.10) : Color.primary.opacity(0.07)
    }

    var body: some View {
        ZStack {
            bgColor.ignoresSafeArea()

            if let snapshot = model.snapshot {
                GeometryReader { geo in
                    let leftWidth = max(295, min(360, geo.size.width * 0.43))
                    HStack(spacing: 14) {
                        leftHeroColumn(snapshot)
                            .frame(width: leftWidth)

                        if rightPanel == .heatmap {
                            rightHeatmapColumn()
                                .frame(maxWidth: .infinity)
                        } else if rightPanel == .widgets {
                            ScrollView {
                                WidgetBoardCanvas(
                                    layout: layout,
                                    isEditing: $editingBoard,
                                    showingGallery: $showingGallery,
                                    snapshot: snapshot,
                                    onSelectPort: { detail = $0 },
                                    onRequestTurnOff: { pendingOff = $0 },
                                    darkOLED: oledBlack
                                )
                            }
                            .frame(maxWidth: .infinity)
                        } else {
                            rightPortsColumn(snapshot)
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
            } else {
                ProgressView("Connecting to charger…")
                    .tint(KCStyle.accent)
            }
        }
        .preferredColorScheme(oledBlack ? .dark : nil)
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = keepAwake
        }
        .onChange(of: keepAwake) { _, awake in
            UIApplication.shared.isIdleTimerDisabled = awake
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
        .sheet(isPresented: $showingGallery) {
            CustomizeHomeView(layout: layout)
                .presentationDetents([.medium, .large])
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
            Text("\(pendingOff?.deviceName ?? "The connected device") will stop charging.")
        }
    }

    func rightPortsColumn(_ snapshot: ChargerSnapshot) -> some View {
        VStack(spacing: 8) {
            ForEach(snapshot.ports) { port in
                DeskPortRow(
                    port: port,
                    batteryFraction: model.pdStatus[port.index]?.batteryFraction,
                    cardBg: cardBg,
                    borderStroke: borderStroke,
                    onInspect: { detail = port },
                    onToggle: { on in
                        if !on && port.isCharging {
                            pendingOff = port
                        } else {
                            Task { await model.setPort(port.index, on: on) }
                        }
                    },
                    disabled: model.busyPorts.contains(port.index)
                )
            }
        }
    }
}
