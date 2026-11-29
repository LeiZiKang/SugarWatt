import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - iOS 26+ native Liquid Glass home prototype (preview only · not wired into HomeView yet)
//
// Option B (chosen 2026-11-29): system `TabView` with three pages (Overview / Energy / Controls)
// plus a prominent-role "+" tab rendered as the separate glass circle, like the system Phone app.
// Tapping "+" puts the Overview board into a Fitness-app-style edit mode: removable cards jiggle
// with ⊖ badges, the nav bar shows a glass "+" (opens the card gallery) and a filled ✓ (Done).

// MARK: - Native jiggle (measured from the iOS Fitness app, 30 fps frame analysis)

/// Fitness-app card jiggle. Measured: compact cards rotate ±0.9°, wide cards ±0.42° (same edge
/// travel ≈ 1.5 pt), period ≈ 0.27 s (≈ 3.75 Hz), neighbouring cards in anti-phase, plus a tiny
/// vertical bob of ≈ ±0.4 pt. No scale change and no sideways drift. Fixed cards do not jiggle.
struct NativeJiggle: ViewModifier {
    let active: Bool
    let isWide: Bool
    /// Position on the board; neighbours alternate phase like the native board.
    let index: Int

    private static let frequency = 3.75 // Hz
    private var amplitude: Double { isWide ? 0.42 : 0.9 } // degrees

    func body(content: Content) -> some View {
        TimelineView(.animation(paused: !active)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            // Anti-phase neighbours + a small per-card offset so rows don't look mechanical.
            let phase = (index.isMultiple(of: 2) ? 0 : Double.pi) + Double(index % 3) * 0.35
            let w = 2 * Double.pi * Self.frequency
            let angle = active ? amplitude * sin(w * t + phase) : 0
            let bob = active ? 0.4 * sin(w * t + phase + .pi / 2) : 0
            content
                .rotationEffect(.degrees(angle))
                .offset(y: bob)
        }
        .animation(.easeOut(duration: 0.2), value: active)
    }
}

/// Fitness-style remove badge: small grey disc with a minus, overlapping the card's top-left corner.
struct NativeRemoveBadge: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "minus")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Color(.label).opacity(0.85))
                .frame(width: 22, height: 22)
                .background(Circle().fill(Color(.systemGray3)))
                .overlay(Circle().strokeBorder(Color(.systemBackground).opacity(0.25), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .contentShape(Circle().inset(by: -8))
        .accessibilityLabel("Remove card")
    }
}

// MARK: - Shared board pieces

@MainActor
private func tileCard(_ kind: KCWidgetKind, _ span: KCWidgetSpan, data: KCWidgetBoardData) -> some View {
    KCWidgetTileContent(kind: kind, span: span, platform: .phone, data: data)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: span == .compact ? 156 : nil, alignment: .topLeading)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(.secondarySystemGroupedBackground)))
}

/// Read-only page board (Energy / Controls): packs tiles into rows like the real Widget Board.
struct PrototypeTileBoard: View {
    let tiles: [(KCWidgetKind, KCWidgetSpan)]
    var data: KCWidgetBoardData = .demo()
    /// Optional full-width card above the tiles.
    var header: AnyView? = nil
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let preset = tiles.map { KCWidgetItem(module: $0.0, enabled: true, span: $0.1) }
        let rows = KCWidgetLayoutStore(platform: .phone, preset: preset).packedRows(columns: 2)
        ScrollView {
            Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                GridRow {
                    Color.clear.frame(height: 0)
                    Color.clear.frame(height: 0)
                }
                if let header {
                    GridRow { header.gridCellColumns(2) }
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    GridRow(alignment: .top) {
                        ForEach(row) { item in
                            tileCard(item.module, item.span, data: data).gridCellColumns(item.span.columns)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .padding(.top, 2)
        }
        .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
    }
}

/// Charging-mode switcher card: three big mode buttons, one tap to switch.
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

// MARK: - Overview board with Fitness-style edit mode

/// Overview: fixed Live Power hero card on top (never jiggles, dims while editing) followed by
/// removable cards, including the Ports list (no separate Ports tab on iPhone).
struct EditableOverviewBoard: View {
    @Binding var isEditing: Bool
    @ObservedObject var layout: KCWidgetLayoutStore
    var data: KCWidgetBoardData = .demo()
    @Environment(\.colorScheme) private var colorScheme

    /// The hero card is pinned like the Fitness app's Activity rings card.
    static let fixedKind: KCWidgetKind = .hero

    private var removable: [KCWidgetItem] {
        layout.visibleItems.filter { $0.module != Self.fixedKind }
    }

    var body: some View {
        let rows = KCWidgetLayoutStore(platform: .phone, preset: removable).packedRows(columns: 2)
        ScrollView {
            Grid(horizontalSpacing: 12, verticalSpacing: 14) {
                // Zero-height sizing row: gives both columns equal width.
                GridRow {
                    Color.clear.frame(height: 0)
                    Color.clear.frame(height: 0)
                }
                GridRow {
                    tileCard(Self.fixedKind, .wide, data: data)
                        .opacity(isEditing ? 0.55 : 1)
                        .gridCellColumns(2)
                }
                ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                    GridRow(alignment: .top) {
                        ForEach(Array(row.enumerated()), id: \.element.id) { column, item in
                            tileCard(item.module, item.span, data: data)
                                .overlay(alignment: .topLeading) {
                                    if isEditing {
                                        NativeRemoveBadge {
                                            withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                                                layout.toggle(item.module)
                                            }
                                        }
                                        .offset(x: -6, y: -8)
                                        .transition(.scale.combined(with: .opacity))
                                    }
                                }
                                .modifier(NativeJiggle(active: isEditing, isWide: item.span == .wide, index: rowIndex * 2 + column))
                                .gridCellColumns(item.span.columns)
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .padding(.top, 2) // the sizing row already adds one row of spacing on top
            .animation(.spring(response: 0.35, dampingFraction: 0.86), value: layout.items)
        }
        .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
        .onLongPressGesture(minimumDuration: 0.5) {
            guard !isEditing else { return }
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { isEditing = true }
        }
    }
}

/// "Add Cards to Overview" gallery, shown from the edit-mode "+" like the Fitness app.
struct CardGallerySheet: View {
    @ObservedObject var layout: KCWidgetLayoutStore
    var data: KCWidgetBoardData = .demo()
    @Environment(\.dismiss) private var dismiss

    private var available: [KCWidgetDescriptor] {
        KCWidgetRegistry.all.filter { $0.kind != EditableOverviewBoard.fixedKind && !layout.isEnabled($0.kind) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    Text("Add Cards to Overview")
                        .font(.title2.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 4)

                    if available.isEmpty {
                        ContentUnavailableView("All Cards Added", systemImage: "checkmark.circle",
                                               description: Text("Remove a card from Overview to add it again."))
                    }

                    ForEach(available) { descriptor in
                        let span = descriptor.defaultSpan(on: .phone)
                        Button {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                                layout.toggle(descriptor.kind)
                                // New cards land right below the pinned hero, like the Fitness app.
                                if let first = layout.items.first(where: { $0.enabled && $0.module != EditableOverviewBoard.fixedKind }),
                                   first.module != descriptor.kind {
                                    layout.moveItem(descriptor.kind, before: first.module)
                                }
                            }
                            dismiss()
                        } label: {
                            VStack(spacing: 10) {
                                tileCard(descriptor.kind, span, data: data)
                                    .frame(maxWidth: span == .compact ? 200 : .infinity)
                                    .allowsHitTesting(false)
                                Text(descriptor.summary)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Add \(descriptor.title)")
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
        }
        .presentationDetents([.large])
    }
}

enum OverviewPreset {
    /// Overview defaults: hero (pinned) + ports + today + equivalents + heatmap; the rest live in the gallery.
    static let items: [KCWidgetItem] = [
        .init(module: .hero, enabled: true, span: .wide),
        .init(module: .ports, enabled: true, span: .wide),
        .init(module: .todayEnergy, enabled: true, span: .compact),
        .init(module: .equivalents, enabled: true, span: .compact),
        .init(module: .heatmap, enabled: true, span: .wide),
        .init(module: .powerRing, enabled: false, span: .compact),
        .init(module: .portDonut, enabled: false, span: .wide),
        .init(module: .rhythm, enabled: false, span: .wide),
        .init(module: .controls, enabled: false, span: .wide),
    ]
}

// MARK: - Option B · 3 pages + prominent "+" (Edit)

@available(iOS 18.0, *)
enum PhoneTabBarStyle {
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

@available(iOS 18.0, *)
struct PhoneHomeTabsPrototype: View {
    enum Page: Hashable { case overview, energy, controls, edit }

    @State private var selection: Page = .overview
    @State private var isEditing: Bool
    @State private var showGallery = false
    @State private var showSettings = false
    @StateObject private var layout = KCWidgetLayoutStore(platform: .phone, preset: OverviewPreset.items)


    init(startEditing: Bool = false) {
        _isEditing = State(initialValue: startEditing)
    }

    var body: some View {
        TabView(selection: $selection) {
            Tab("Overview", systemImage: "bolt.circle.fill", value: Page.overview) {
                NavigationStack {
                    EditableOverviewBoard(isEditing: $isEditing, layout: layout)
                        .navigationTitle(isEditing ? "" : "Desk Charger")
                        // Like the Fitness app, edit mode drops the large title so cards sit under the buttons.
                        .navigationBarTitleDisplayMode(isEditing ? .inline : .large)
                        .toolbar { overviewToolbar }
                }
            }
            Tab("Energy", systemImage: "calendar", value: Page.energy) {
                page("Energy", tiles: [(.heatmap, .wide), (.portDonut, .wide), (.rhythm, .wide)])
            }
            Tab("Controls", systemImage: "slider.horizontal.3", value: Page.controls) {
                page("Controls", header: AnyView(PrototypeModeCard()), tiles: [(.controls, .wide), (.powerRing, .compact), (.todayEnergy, .compact)])
            }
            // Never actually shown: selecting it switches Overview into edit mode instead.
            Tab("Edit Overview", systemImage: "plus", value: Page.edit, role: PhoneTabBarStyle.editRole) {
                Color.clear
            }
        }
        .tint(KCStyle.accent)
        .onChange(of: selection) { _, newValue in
            guard newValue == .edit else { return }
            selection = .overview
            withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { isEditing = true }
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: isEditing) { _, new in new }
        .sheet(isPresented: $showGallery) {
            CardGallerySheet(layout: layout)
        }
        .sheet(isPresented: $showSettings) {
            Text("Device & Settings").font(.headline).presentationDetents([.medium])
        }
    }

    @ToolbarContentBuilder
    private var overviewToolbar: some ToolbarContent {
        if isEditing {
            ToolbarItem(placement: .topBarLeading) {
                Button { showGallery = true } label: { Image(systemName: "plus") }
                    .tint(.primary) // neutral glass "+", only Done carries the accent color
                    .accessibilityLabel("Add Cards")
            }
            ToolbarItem(placement: .topBarTrailing) {
                doneButton
            }
        } else {
            ToolbarItem(placement: .topBarTrailing) {
                Button { showSettings = true } label: { Image(systemName: "gearshape") }
                    .accessibilityLabel("Device & Settings")
            }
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

    private func page(_ title: String, header: AnyView? = nil, tiles: [(KCWidgetKind, KCWidgetSpan)]) -> some View {
        NavigationStack {
            PrototypeTileBoard(tiles: tiles, header: header)
                .navigationTitle(title)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { showSettings = true } label: { Image(systemName: "gearshape") }
                            .accessibilityLabel("Device & Settings")
                    }
                }
        }
    }
}

// MARK: - Previews

#Preview("Home · Tabs + Edit") {
    if #available(iOS 18.0, *) {
        PhoneHomeTabsPrototype()
    }
}

#Preview("Home · Tabs + Edit · Dark") {
    if #available(iOS 18.0, *) {
        PhoneHomeTabsPrototype()
            .preferredColorScheme(.dark)
    }
}

#Preview("Home · Editing (+ / ✓ / jiggle)") {
    if #available(iOS 18.0, *) {
        PhoneHomeTabsPrototype(startEditing: true)
    }
}

#Preview("Overview · Editing (jiggle)") {
    @Previewable @State var editing = true
    @Previewable @StateObject var layout = KCWidgetLayoutStore(platform: .phone, preset: OverviewPreset.items)
    NavigationStack {
        EditableOverviewBoard(isEditing: $editing, layout: layout)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(editing ? "Done" : "Edit") { withAnimation { editing.toggle() } }
                }
            }
    }
}

#Preview("Card Gallery") {
    @Previewable @StateObject var layout = KCWidgetLayoutStore(platform: .phone, preset: OverviewPreset.items)
    CardGallerySheet(layout: layout)
}
