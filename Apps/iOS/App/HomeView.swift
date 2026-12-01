import SwiftUI
import UIKit
import KangChargeCore
import KangChargeUI

/// Root of the configured app: StandBy desk dashboard in landscape, Liquid Glass tabs in portrait.
struct HomeView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var ceremony: StandByCeremonyPhase = .idle
    /// True once the ceremony for the current landscape session has started.
    @State private var ceremonyStarted = false
    @State private var ceremonyTask: Task<Void, Never>?

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height && geo.size.width >= 500
            // Cover the very first landscape frame with black before the task starts.
            let phase: StandByCeremonyPhase = isLandscape && !ceremonyStarted && !reduceMotion ? .blackout : ceremony
            ZStack {
                // Kept alive (just hidden) in landscape, so the selected tab, edit mode,
                // open sheets and scroll position survive a rotation.
                HomeTabsView()
                    .opacity(isLandscape ? 0 : 1)
                    .allowsHitTesting(!isLandscape)
                    .accessibilityHidden(isLandscape)
                if isLandscape {
                    // Docking sideways plays a short ceremony: black screen, frosted glass with
                    // "StandBy Mode", then the desk dashboard fades in underneath.
                    StandByCeremony(phase: phase) { LandscapeDashboardView() }
                        .transition(reduceMotion ? .opacity : .identity)
                }
            }
            .animation(.easeInOut(duration: 0.22), value: isLandscape)
            .onAppear { if isLandscape { startCeremony() } }
            .onChange(of: isLandscape) { _, landscape in
                if landscape { startCeremony() } else { stopCeremony() }
            }
        }
        .fullScreenCover(isPresented: $model.showsPowerDetail) {
            PowerDetailView().environmentObject(model)
        }
    }

    private func startCeremony() {
        ceremonyTask?.cancel()
        ceremonyStarted = true
        guard !reduceMotion else { ceremony = .idle; return }
        ceremony = .blackout
        ceremonyTask = Task { await StandByCeremonyPhase.play { ceremony = $0 } }
    }

    private func stopCeremony() {
        ceremonyTask?.cancel()
        ceremonyTask = nil
        ceremonyStarted = false
        ceremony = .idle
    }
}

/// Portrait home: system `TabView` (Liquid Glass on iOS 26+) with Overview / Energy / Controls and a
/// prominent "+" glass circle that puts the Overview board into Fitness-style edit mode.
struct HomeTabsView: View {
    enum Page: Hashable { case overview, energy, controls, edit }

    @EnvironmentObject private var model: AppModel
    @Environment(\.colorScheme) private var colorScheme
    @StateObject private var layout = KCWidgetLayoutStore(platform: .phone)
    @State private var selection: Page = .overview
    @State private var isEditing: Bool
    @State private var showGallery = false
    @State private var showSettings = false
    @State private var detail: PortSnapshot?
    @State private var pendingOff: PortSnapshot?
    @AppStorage("sugarwatt.ios.dismissedHomeTip") private var dismissedHomeTip = false

    init(startEditing: Bool = false) {
        _isEditing = State(initialValue: startEditing)
    }

    var body: some View {
        tabs
            .tint(KCStyle.accent)
            .sensoryFeedback(.impact(weight: .medium), trigger: isEditing) { _, new in new }
            .sheet(isPresented: $showGallery) {
                CardGallerySheet(layout: layout, data: galleryData)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView().environmentObject(model)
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
            .overlay(alignment: .top) { toastView }
    }

    @ViewBuilder
    private var tabs: some View {
        if #available(iOS 18.0, *) {
            TabView(selection: $selection) {
                Tab("Overview", systemImage: "bolt.circle.fill", value: Page.overview) {
                    overviewPage
                }
                Tab("Energy", systemImage: "calendar", value: Page.energy) {
                    NavigationStack {
                        EnergyAnalyticsView()
                            .toolbar { settingsButton }
                    }
                }
                Tab("Controls", systemImage: "slider.horizontal.3", value: Page.controls) {
                    NavigationStack {
                        ControlsPage()
                            .navigationTitle("Controls")
                            .toolbar { settingsButton }
                    }
                }
                // Never shown: selecting it switches Overview into edit mode instead.
                Tab("Edit Overview", systemImage: "plus", value: Page.edit, role: HomeTabStyle.editRole) {
                    Color.clear
                }
            }
            .onChange(of: selection) { _, newValue in
                guard newValue == .edit else { return }
                selection = .overview
                withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { isEditing = true }
            }
        } else {
            // iOS 17: classic tab bar; edit mode is reached from the Overview toolbar.
            TabView(selection: $selection) {
                overviewPage
                    .tabItem { Label("Overview", systemImage: "bolt.circle.fill") }
                    .tag(Page.overview)
                NavigationStack { EnergyAnalyticsView().toolbar { settingsButton } }
                    .tabItem { Label("Energy", systemImage: "calendar") }
                    .tag(Page.energy)
                NavigationStack { ControlsPage().navigationTitle("Controls").toolbar { settingsButton } }
                    .tabItem { Label("Controls", systemImage: "slider.horizontal.3") }
                    .tag(Page.controls)
            }
        }
    }

    // MARK: Overview

    private var overviewPage: some View {
        NavigationStack {
            ScrollView {
                if let snapshot = model.snapshot {
                    VStack(alignment: .leading, spacing: 14) {
                        if !dismissedHomeTip && !isEditing { homeTip }
                        OverviewBoard(
                            layout: layout,
                            isEditing: $isEditing,
                            snapshot: snapshot,
                            onSelectPort: { detail = $0 },
                            onOpenEnergy: { selection = .energy }
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 2)
                    .padding(.bottom, 16)
                } else {
                    offlineOrLoading.padding(.top, 80)
                }
            }
            .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
            .refreshable { await model.refresh() }
            .navigationTitle(isEditing ? "" : (model.snapshot?.deviceName ?? AppConfig.deviceName))
            // Like the Fitness app, edit mode drops the large title so cards sit under the buttons.
            .navigationBarTitleDisplayMode(isEditing ? .inline : .large)
            .toolbar { overviewToolbar }
        }
    }

    @ToolbarContentBuilder
    private var overviewToolbar: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .topBarLeading) {
                Button { showGallery = true } label: { Image(systemName: "plus") }
                    .tint(.primary) // neutral glass "+", only Done carries the accent colour
                    .accessibilityLabel("Add Cards")
            }
            ToolbarItem(placement: .topBarTrailing) {
                doneButton
            }
        } else {
            if #unavailable(iOS 18.0) {
                ToolbarItem(placement: .topBarLeading) {
                    Button { enterEditing() } label: { Image(systemName: "square.grid.2x2") }
                        .accessibilityLabel("Edit Overview")
                }
            }
            settingsButton
        }
    }

    private var settingsButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button { showSettings = true } label: { Image(systemName: "gearshape") }
                .accessibilityLabel("Device & Settings")
        }
    }

    @ViewBuilder
    private var doneButton: some View {
        let button = Button {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) { isEditing = false }
        } label: {
            Image(systemName: "checkmark")
        }
        .accessibilityLabel("Done")
        if #available(iOS 26.0, *) {
            button.buttonStyle(.glassProminent).tint(KCStyle.accent)
        } else {
            button.fontWeight(.semibold)
        }
    }

    private func enterEditing() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { isEditing = true }
    }

    private var homeTip: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "sparkles")
                .font(.callout.weight(.semibold))
                .foregroundStyle(KCStyle.accent)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text("Make Overview Yours")
                    .font(.caption.weight(.bold))
                Text("Tap + to edit: drag cards to reorder, tap − to remove, or add new cards from the gallery.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button {
                withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) { dismissedHomeTip = true }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.tertiary)
                    .padding(4)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Dismiss tip")
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(KCStyle.accent.opacity(colorScheme == .dark ? 0.12 : 0.08))
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(KCStyle.accent.opacity(0.28), lineWidth: 1))
        )
        .transition(.move(edge: .top).combined(with: .opacity))
    }

    @ViewBuilder
    private var offlineOrLoading: some View {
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
                .frame(maxWidth: .infinity)
        }
    }

    @ViewBuilder
    private var toastView: some View {
        if let toast = model.toast {
            Text(toast)
                .font(.callout)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(.regularMaterial, in: Capsule())
                .padding(.top, 8)
                .accessibilityAddTraits(.updatesFrequently)
                .allowsHitTesting(false)
                .transition(.move(edge: .top).combined(with: .opacity))
        }
    }

    private var galleryData: KCWidgetBoardData {
        KCWidgetBoardData(
            snapshot: model.snapshot ?? KCDemo.snapshot(),
            energySummary: model.energySummary,
            energyAnalytics: model.energyAnalytics,
            isOnline: model.isOnline,
            batteryByPort: model.pdStatus.compactMapValues(\.batteryFraction),
            strategy: model.strategy,
            thermal: model.thermal
        )
    }
}

@available(iOS 18.0, *)
enum HomeTabStyle {
    /// The "+" uses the prominent role (separate glass circle, like the Phone app's search button).
    /// Before `.prominent` existed, `.search` gets the same treatment.
    static var editRole: TabRole {
        if #available(iOS 27.0, *) {
            return .prominent
        } else {
            return .search
        }
    }
}

// MARK: - Previews

#Preview("Home · Tabs") {
    HomeTabsView()
        .environmentObject(AppModel(previewDemo: true))
}

#Preview("Home · Editing") {
    HomeTabsView(startEditing: true)
        .environmentObject(AppModel(previewDemo: true))
}

#Preview("Home · Dark") {
    HomeTabsView()
        .environmentObject(AppModel(previewDemo: true))
        .preferredColorScheme(.dark)
}

#Preview("Controls Page") {
    NavigationStack {
        ControlsPage().navigationTitle("Controls")
    }
    .environmentObject(AppModel(previewDemo: true))
}

#Preview("Card Gallery") {
    CardGallerySheet(layout: KCWidgetLayoutStore(platform: .phone, inMemory: true), data: .demo())
}
