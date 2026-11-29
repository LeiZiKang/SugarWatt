import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - iOS 26 native Liquid Glass tab bar prototypes (preview only · not wired into HomeView)
//
// Both options use the system `TabView` with the iOS 18+ `Tab` API, so iOS 26 renders the
// Liquid Glass bottom bar itself (wide capsule + separate circular button for the `.search`
// role tab), exactly like the system Phone app. Older systems fall back to a regular tab bar.

/// Read-only demo board: packs widget tiles into rows like the real Widget Board.
struct PrototypeTileBoard: View {
    let tiles: [(KCWidgetKind, KCWidgetSpan)]
    var data: KCWidgetBoardData = .demo()
    /// Optional full-width card shown above the tiles (Option B's mode switcher).
    var header: AnyView? = nil
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let preset = tiles.map { KCWidgetItem(module: $0.0, enabled: true, span: $0.1) }
        let rows = KCWidgetLayoutStore(platform: .phone, preset: preset).packedRows(columns: 2)
        ScrollView {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                if let header {
                    GridRow {
                        header.gridCellColumns(2)
                    }
                }
                GridRow {
                    Color.clear.frame(height: 0)
                    Color.clear.frame(height: 0)
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    GridRow(alignment: .top) {
                        ForEach(row) { item in
                            KCWidgetTileContent(kind: item.module, span: item.span, platform: .phone, data: data)
                                .padding(14)
                                .frame(maxWidth: .infinity, minHeight: item.span == .compact ? 156 : nil, alignment: .topLeading)
                                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
                                .gridCellColumns(item.span.columns)
                        }
                    }
                }
            }
            .padding(16)
        }
        .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
    }
}

/// Settings button shared by both options (settings moves to the top-right nav bar).
private struct PrototypeSettingsButton: ToolbarContent {
    @Binding var showSettings: Bool

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button { showSettings = true } label: {
                Image(systemName: "gearshape")
            }
            .accessibilityLabel("Device & Settings")
        }
    }
}

/// The Widget Store tab uses the prominent role (separate glass circle, like the Phone app's
/// search button). Before `.prominent` existed, `.search` gets the same treatment.
@available(iOS 18.0, *)
enum PhoneTabBarStyle {
    static var storeRole: TabRole {
        if #available(iOS 27.0, *) {
            return .prominent
        } else {
            return .search
        }
    }
}

/// Option B's charging-mode switcher card: three big mode buttons, one tap to switch.
struct PrototypeModeCard: View {
    @State private var mode: ChargingStrategy = .fast
    static let modes: [ChargingStrategy] = [.fast, .slow, .highPerformance]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Charging Mode", systemImage: "slider.horizontal.3")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(mode.localizedName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(KCStyle.accent)
            }
            HStack(spacing: 8) {
                ForEach(Self.modes) { option in
                    let isOn = option == mode
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.82)) { mode = option }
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
                    .accessibilityAddTraits(isOn ? .isSelected : [])
                }
            }
        }
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
        .sensoryFeedback(.selection, trigger: mode)
    }
}

// MARK: - Option A · Tabs = charging modes

/// Option A: the big glass capsule holds the charging modes (tap = switch mode);
/// the separate glass circle is the Widget Store.
@available(iOS 18.0, *)
struct PhoneTabBarOptionA: View {
    enum Selection: Hashable {
        case mode(ChargingStrategy)
        case store
    }

    @State private var selection: Selection = .mode(.fast)
    @StateObject private var layout = KCWidgetLayoutStore(platform: .phone, inMemory: true)
    @State private var showSettings = false

    static let modes: [ChargingStrategy] = [.fast, .slow, .highPerformance]

    /// The board stays the same whichever mode is active; only the charger behavior changes.
    private let homeTiles: [(KCWidgetKind, KCWidgetSpan)] = [
        (.hero, .wide), (.equivalents, .compact), (.todayEnergy, .compact), (.ports, .wide), (.heatmap, .wide)
    ]

    var body: some View {
        TabView(selection: $selection) {
            ForEach(Self.modes) { mode in
                Tab(mode.localizedName, systemImage: mode.symbol, value: Selection.mode(mode)) {
                    NavigationStack {
                        PrototypeTileBoard(tiles: homeTiles)
                            .navigationTitle("Desk Charger")
                            .toolbar { PrototypeSettingsButton(showSettings: $showSettings) }
                    }
                }
            }
            Tab("Widget Store", systemImage: "plus", value: Selection.store, role: PhoneTabBarStyle.storeRole) {
                NavigationStack {
                    KCWidgetStoreView(layout: layout)
                        .navigationTitle("Widget Store")
                }
            }
        }
        .tint(KCStyle.accent)
        .sensoryFeedback(.selection, trigger: selection)
        .sheet(isPresented: $showSettings) {
            Text("Device & Settings").font(.headline).presentationDetents([.medium])
        }
    }
}

// MARK: - Option B · Tabs = pages

/// Option B: the big glass capsule is page navigation (Overview / Energy / Ports), like the
/// Phone app; the separate glass circle is the Widget Store. Charging mode lives on the
/// Overview page as a card.
@available(iOS 18.0, *)
struct PhoneTabBarOptionB: View {
    enum Page: Hashable {
        case overview, energy, ports, store
    }

    @State private var selection: Page = .overview
    @StateObject private var layout = KCWidgetLayoutStore(platform: .phone, inMemory: true)
    @State private var showSettings = false

    var body: some View {
        TabView(selection: $selection) {
            Tab("Overview", systemImage: "bolt.circle.fill", value: Page.overview) {
                page("Desk Charger", header: AnyView(PrototypeModeCard()), tiles: [
                    (.hero, .wide), (.equivalents, .compact), (.todayEnergy, .compact)
                ])
            }
            Tab("Energy", systemImage: "calendar", value: Page.energy) {
                page("Energy", tiles: [(.heatmap, .wide), (.portDonut, .wide), (.rhythm, .wide)])
            }
            Tab("Ports", systemImage: "cable.connector", value: Page.ports) {
                page("Ports", tiles: [(.ports, .wide), (.powerRing, .compact), (.todayEnergy, .compact)])
            }
            Tab("Widget Store", systemImage: "plus", value: Page.store, role: PhoneTabBarStyle.storeRole) {
                NavigationStack {
                    KCWidgetStoreView(layout: layout)
                        .navigationTitle("Widget Store")
                }
            }
        }
        .tint(KCStyle.accent)
        .sheet(isPresented: $showSettings) {
            Text("Device & Settings").font(.headline).presentationDetents([.medium])
        }
    }

    private func page(_ title: String, header: AnyView? = nil, tiles: [(KCWidgetKind, KCWidgetSpan)]) -> some View {
        NavigationStack {
            PrototypeTileBoard(tiles: tiles, header: header)
                .navigationTitle(title)
                .toolbar { PrototypeSettingsButton(showSettings: $showSettings) }
        }
    }
}

// MARK: - Previews

#Preview("Tab Bar · Option A · Modes") {
    if #available(iOS 18.0, *) {
        PhoneTabBarOptionA()
    }
}

#Preview("Tab Bar · Option B · Pages") {
    if #available(iOS 18.0, *) {
        PhoneTabBarOptionB()
    }
}

#Preview("Tab Bar · Option B · Dark") {
    if #available(iOS 18.0, *) {
        PhoneTabBarOptionB()
            .preferredColorScheme(.dark)
    }
}

