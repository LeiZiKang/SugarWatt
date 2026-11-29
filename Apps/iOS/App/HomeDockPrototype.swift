import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - iOS Split Floating Dock (prototype · not wired into HomeView yet)

/// How the mode island presents charging modes.
enum PhoneDockModeStyle: String, CaseIterable, Identifiable {
    /// Compact pill showing the active mode; tap opens a menu with every mode.
    case compactMenu
    /// Icon segments for the three featured modes (matches the design mock).
    case segments

    var id: String { rawValue }
    var title: String {
        switch self {
        case .compactMenu: return "Pill + Menu"
        case .segments: return "Icon Segments"
        }
    }
}

/// Split floating dock for iPhone: `[Mode Island]` + `[+ Widget Store | Settings]`.
/// Horizontal at the bottom in portrait; vertical trailing rail in landscape / iPad / Duo inner screen.
struct PhoneSplitDock: View {
    var axis: Axis = .horizontal
    var modeStyle: PhoneDockModeStyle = .compactMenu
    @Binding var mode: ChargingStrategy
    var storeOpen: Bool = false
    var onOpenStore: () -> Void = {}
    var onOpenSettings: () -> Void = {}

    static let featuredModes: [ChargingStrategy] = [.fast, .slow, .highPerformance]

    var body: some View {
        (stack(spacing: 10)) {
            modeIsland
            toolIsland
        }
        .sensoryFeedback(.selection, trigger: mode)
    }

    // MARK: Islands

    @ViewBuilder
    private var modeIsland: some View {
        switch modeStyle {
        case .compactMenu: compactModePill
        case .segments: modeSegments
        }
    }

    private var compactModePill: some View {
        Menu {
            Picker("Charging Mode", selection: $mode) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    Label(strategy.localizedName, systemImage: strategy.symbol).tag(strategy)
                }
            }
        } label: {
            Group {
                if axis == .horizontal {
                    HStack(spacing: 7) {
                        Image(systemName: mode.symbol)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(KCStyle.accent)
                        Text(mode.localizedName)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 9.5, weight: .bold))
                            .foregroundStyle(Color(.secondaryLabel))
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                } else {
                    Image(systemName: mode.symbol)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(KCStyle.accent)
                        .frame(width: 44, height: 44)
                }
            }
            .contentShape(Capsule())
        }
        // Menu tints its label with the accent color; keep text neutral so only the mode icon is orange.
        .tint(.primary)
        .kcGlassCapsule()
        .accessibilityLabel("Charging Mode: \(mode.localizedName)")
    }

    private var modeSegments: some View {
        (stack(spacing: 2)) {
            ForEach(Self.featuredModes) { strategy in
                Button {
                    withAnimation(.spring(response: 0.26, dampingFraction: 0.82)) { mode = strategy }
                } label: {
                    KCDockIconLabel(symbol: strategy.symbol, isActive: mode == strategy)
                        .frame(width: 36, height: 36)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(strategy.localizedName)
            }
        }
        .padding(4)
        .kcGlassCapsule()
    }

    private var toolIsland: some View {
        (stack(spacing: 2)) {
            Button { onOpenStore() } label: {
                KCDockIconLabel(symbol: "plus", isActive: storeOpen)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open Widget Store")

            Button { onOpenSettings() } label: {
                KCDockIconLabel(symbol: "gearshape")
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Device & Settings")
        }
        .padding(4)
        .kcGlassCapsule()
    }

    /// Horizontal in portrait, vertical on the landscape rail.
    private func stack(spacing: CGFloat) -> AnyLayout {
        axis == .horizontal ? AnyLayout(HStackLayout(spacing: spacing)) : AnyLayout(VStackLayout(spacing: spacing))
    }
}

extension View {
    /// Pins a `PhoneSplitDock` to the bottom (portrait) or trailing edge (landscape) and reserves
    /// safe-area space so scrolling content never hides behind it.
    func phoneSplitDock(axis: Axis, @ViewBuilder dock: () -> PhoneSplitDock) -> some View {
        let dockView = dock()
        return Group {
            if axis == .horizontal {
                self.safeAreaInset(edge: .bottom, spacing: 0) {
                    dockView.padding(.bottom, 6).frame(maxWidth: .infinity)
                }
            } else {
                self.safeAreaInset(edge: .trailing, spacing: 0) {
                    dockView.padding(.trailing, 10).frame(maxHeight: .infinity)
                }
            }
        }
    }
}

// MARK: - Prototype home shell (#Preview only)

/// Variants compared in the interactive preview.
enum PhoneHomeNavVariant: String, CaseIterable, Identifiable {
    case topToolbar = "Current · Top + / •••"
    case splitDock = "New · Split Dock"
    var id: String { rawValue }
}

/// Self-contained home mock driven by demo data, so the comparison renders without a charger.
struct PhoneHomeDockPrototype: View {
    @State var variant: PhoneHomeNavVariant = .splitDock
    @State var modeStyle: PhoneDockModeStyle = .compactMenu
    @State private var mode: ChargingStrategy = .fast
    @State private var showStore = false
    @State private var showSettings = false
    @Environment(\.colorScheme) private var colorScheme

    private let data = KCWidgetBoardData.demo()
    private let tiles: [(KCWidgetKind, KCWidgetSpan)] = [
        (.hero, .wide), (.equivalents, .compact), (.todayEnergy, .compact),
        (.ports, .wide), (.heatmap, .wide), (.portDonut, .wide)
    ]

    var body: some View {
        GeometryReader { geo in
            let isRail = geo.size.width > geo.size.height && geo.size.width >= 500
            NavigationStack {
                ScrollView {
                    VStack(spacing: 12) {
                        controlsBar
                        board(columns: isRail ? 2 : 1)
                    }
                    .padding(16)
                }
                .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
                .navigationTitle(data.snapshot.deviceName)
                .navigationBarTitleDisplayMode(isRail ? .inline : .large)
                .toolbar {
                    if variant == .topToolbar { legacyToolbar }
                }
                .modifier(DockIfNeeded(enabled: variant == .splitDock, axis: isRail ? .vertical : .horizontal) {
                    PhoneSplitDock(
                        axis: isRail ? .vertical : .horizontal,
                        modeStyle: modeStyle,
                        mode: $mode,
                        storeOpen: showStore,
                        onOpenStore: { showStore = true },
                        onOpenSettings: { showSettings = true }
                    )
                })
                .sheet(isPresented: $showStore) {
                    Text("Widget Store").font(.headline).presentationDetents([.medium])
                }
                .sheet(isPresented: $showSettings) {
                    Text("Device & Settings").font(.headline).presentationDetents([.medium])
                }
            }
        }
    }

    /// Preview-only switches to flip between variants inside Canvas.
    private var controlsBar: some View {
        VStack(spacing: 8) {
            Picker("Navigation", selection: $variant) {
                ForEach(PhoneHomeNavVariant.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            if variant == .splitDock {
                Picker("Mode Island", selection: $modeStyle) {
                    ForEach(PhoneDockModeStyle.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            }
        }
    }

    /// Packs tiles into rows the same way the real board does (1×1 = 1 column, 2×1 = 2 columns).
    /// `columns` is 1 for the iPhone single-column board and 2 for the landscape double-column board.
    private func board(columns: Int) -> some View {
        let preset = tiles.map { KCWidgetItem(module: $0.0, enabled: true, span: $0.1) }
        let rows = KCWidgetLayoutStore(platform: .phone, preset: preset).packedRows(columns: columns * 2)
        return Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            // Invisible sizing row so every grid column gets an equal width.
            GridRow {
                ForEach(0..<(columns * 2), id: \.self) { _ in Color.clear.frame(height: 0) }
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
    }

    @ToolbarContentBuilder
    private var legacyToolbar: some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button { showStore = true } label: { Image(systemName: "plus") }
            Menu {
                Button("Device & Settings", systemImage: "gearshape") { showSettings = true }
            } label: {
                Image(systemName: "ellipsis")
            }
        }
    }
}

private struct DockIfNeeded: ViewModifier {
    let enabled: Bool
    let axis: Axis
    let dock: () -> PhoneSplitDock

    func body(content: Content) -> some View {
        if enabled {
            content.phoneSplitDock(axis: axis, dock: dock)
        } else {
            content
        }
    }
}

// MARK: - Previews

#Preview("Home Nav · Top Toolbar vs Split Dock") {
    PhoneHomeDockPrototype()
}

#Preview("Split Dock · Landscape Rail", traits: .landscapeLeft) {
    PhoneHomeDockPrototype()
}

#Preview("Split Dock · Islands Only") {
    @Previewable @State var mode: ChargingStrategy = .fast
    VStack(spacing: 28) {
        PhoneSplitDock(modeStyle: .compactMenu, mode: $mode)
        PhoneSplitDock(modeStyle: .segments, mode: $mode, storeOpen: true)
        HStack(spacing: 40) {
            PhoneSplitDock(axis: .vertical, modeStyle: .compactMenu, mode: $mode)
            PhoneSplitDock(axis: .vertical, modeStyle: .segments, mode: $mode)
        }
    }
    .padding(40)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(.systemGroupedBackground))
}
