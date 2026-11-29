import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

enum SidebarDestination: Hashable {
    case overview
    case energy
    case controls
    case device
    case port(Int)
}

/// Apple Music-inspired native macOS workspace:
/// translucent vibrancy sidebar on the left, borderless editorial canvas on the right,
/// and a subtle floating frosted-glass control capsule anchored at the bottom.
struct DashboardView: View {
    @EnvironmentObject private var store: ChargerStore
    @EnvironmentObject private var updater: UpdateChecker
    @Environment(\.colorScheme) private var colorScheme
    @State private var selection: SidebarDestination = .overview
    @State private var showChangelog = false

    /// v2.2 prototype gate: adaptive Bento Overview + Widget Store (previews only until approved).
    private let bentoOverview: Bool
    @StateObject private var widgetLayout = KCWidgetLayoutStore(platform: .mac, inMemory: ChargerStore.isRunningInPreview)
    @State private var isEditingBoard = false
    @State private var isStoreOpen = false

    init(
        initialSelection: SidebarDestination = .overview,
        bentoOverview: Bool = true,
        storeOpen: Bool = false,
        editingBoard: Bool = false
    ) {
        _selection = State(initialValue: initialSelection)
        self.bentoOverview = bentoOverview
        _isStoreOpen = State(initialValue: storeOpen)
        _isEditingBoard = State(initialValue: editingBoard)
    }

    private var showsWidgetStore: Bool { bentoOverview && selection == .overview }

    private var canvasBg: Color { KCStyle.canvasBackground(for: colorScheme) }

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 205, ideal: 226, max: 260)
        } detail: {
            ZStack(alignment: .bottom) {
                detailCanvas
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(canvasBg)

                // Soft ceramic fade scrim & floating capsule (hidden on Controls canvas to avoid overlapping sliders)
                if selection != .controls {
                    LinearGradient(
                        colors: [canvasBg.opacity(0), canvasBg.opacity(0.88), canvasBg],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 82)
                    .allowsHitTesting(false)
                }

                VStack(spacing: 10) {
                    if let toast = store.toast {
                        ToastPill(toast: toast)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                    if selection != .controls {
                        HStack(spacing: 10) {
                            FloatingControlBar()
                            FloatingUtilityDock(isStoreOpen: showsWidgetStore ? $isStoreOpen : nil)
                        }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                    } else {
                        HStack {
                            Spacer()
                            FloatingUtilityDock()
                        }
                        .transition(.opacity)
                    }
                }
                .animation(.spring(response: 0.28, dampingFraction: 0.85), value: selection)
                .padding(.bottom, 14)
                .padding(.horizontal, 20)

                if showsWidgetStore && isStoreOpen {
                    widgetStorePanel
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(.spring(response: 0.32, dampingFraction: 0.86), value: isStoreOpen)
        }
        .navigationSplitViewStyle(.balanced)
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

    // MARK: - Sidebar (macOS Vibrancy)

    private var sidebar: some View {
        List(selection: $selection) {
            Section {
                NavigationLink(value: SidebarDestination.overview) {
                    Label {
                        Text(String(localized: "Overview"))
                    } icon: {
                        Image(systemName: "bolt.circle").foregroundStyle(.secondary)
                    }
                }
                NavigationLink(value: SidebarDestination.energy) {
                    HStack {
                        Label {
                            Text(String(localized: "Daily Energy"))
                        } icon: {
                            Image(systemName: "calendar").foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(KCFormat.energy(wattHours: store.energySummary.todayWattHours))
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                }
                NavigationLink(value: SidebarDestination.controls) {
                    Label {
                        Text(String(localized: "Controls"))
                    } icon: {
                        Image(systemName: "slider.horizontal.3").foregroundStyle(.secondary)
                    }
                }
                NavigationLink(value: SidebarDestination.device) {
                    Label {
                        Text(String(localized: "Hardware"))
                    } icon: {
                        Image(systemName: "cpu").foregroundStyle(.secondary)
                    }
                }
            }

            Section(String(localized: "Ports")) {
                ForEach(store.ports) { port in
                    NavigationLink(value: SidebarDestination.port(port.index)) {
                        HStack(spacing: 8) {
                            Image(systemName: KCDeviceSymbol.systemName(for: port, style: .hardware))
                                .font(.system(size: 13))
                                .foregroundStyle(port.isCharging ? .primary : .secondary)
                                .frame(width: 18)

                            VStack(alignment: .leading, spacing: 1) {
                                Text(port.deviceName ?? KCFormat.portDisplayName(port))
                                    .font(.callout)
                                    .foregroundStyle(port.enabled ? .primary : .secondary)
                                    .lineLimit(1)
                                if port.deviceName != nil {
                                    Text(KCFormat.portDisplayName(port))
                                        .font(.caption2)
                                        .foregroundStyle(.tertiary)
                                }
                            }

                            Spacer(minLength: 4)

                            if port.isCharging {
                                Text("\(KCFormat.watts(port.power)) W")
                                    .font(.caption.weight(.medium))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                                Circle()
                                    .fill(KCStyle.charging)
                                    .frame(width: 5, height: 5)
                            } else if !port.enabled {
                                Text(String(localized: "Off"))
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .listStyle(.sidebar)
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    StatusDot(connection: store.connection)
                    Text(store.deviceName)
                        .font(.headline.weight(.semibold))
                        .lineLimit(1)
                }
                HStack(spacing: 4) {
                    Text(store.facts.localizedName)
                    if store.isDemo {
                        Text("·")
                        Text(String(localized: "Sample"))
                    }
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 10)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button {
                showChangelog = true
            } label: {
                HStack(spacing: 6) {
                    Text("v\(AppMetadataStore.formattedAppVersion(fallback: "2.1.0"))")
                        .font(.caption2.weight(.medium))
                        .monospacedDigit()
                        .foregroundStyle(.tertiary)
                    Spacer()
                    Image(systemName: "sparkles")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.quaternary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(String(localized: "View What's New & Changelog"))
        }
    }

    // MARK: - Widget Store Panel (rises from the tool island)

    private var widgetStorePanel: some View {
        HStack {
            Spacer()
            KCWidgetStoreView(layout: widgetLayout, isEditingBoard: $isEditingBoard) {
                isStoreOpen = false
            }
            .frame(width: 400, height: 500)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
            .shadow(color: .black.opacity(0.22), radius: 24, y: 10)
        }
        .padding(.trailing, 20)
        .padding(.bottom, 66)
        .frame(maxHeight: .infinity, alignment: .bottom)
    }

    // MARK: - Detail Canvas Router

    @ViewBuilder
    private var detailCanvas: some View {
        switch selection {
        case .overview:
            if bentoOverview {
                BentoOverviewCanvas(
                    layout: widgetLayout,
                    isEditing: $isEditingBoard,
                    onSelectPort: { selection = .port($0.index) },
                    onOpenEnergy: { selection = .energy }
                )
            } else {
                OverviewCanvas(onSelectPort: { selection = .port($0.index) })
            }
        case .energy:
            EnergyCalendarCanvas()
        case .controls:
            ControlsCanvas()
        case .device:
            DeviceInfoCanvas()
        case .port(let index):
            PortDetailCanvas(portIndex: index)
        }
    }
}

// MARK: - Store Adapters for Shared KangChargeUI Atoms

extension ChargerStore.Connection {
    /// Maps the store connection onto the platform-neutral package state.
    var kcState: KCConnectionState {
        switch self {
        case .connecting: return .connecting
        case .online: return .online
        case .offline(let msg): return .offline(msg)
        }
    }
}

extension StatusDot {
    init(connection: ChargerStore.Connection) {
        self.init(state: connection.kcState)
    }
}

extension ToastPill {
    init(toast: ChargerStore.Toast) {
        self.init(message: toast.message, isError: toast.isError)
    }
}
