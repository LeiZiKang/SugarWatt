import SwiftUI
import UIKit
import UniformTypeIdentifiers
import KangChargeCore
import KangChargeUI

/// Overview page board: the Live Power hero card is pinned on top (never jiggles, dims while
/// editing), followed by the user's removable cards — including the Ports list, since iPhone has
/// no separate Ports tab. Edit mode works like the iOS Fitness app.
struct OverviewBoard: View {
    @EnvironmentObject private var model: AppModel
    @ObservedObject var layout: KCWidgetLayoutStore
    @Binding var isEditing: Bool
    let snapshot: ChargerSnapshot
    var onSelectPort: (PortSnapshot) -> Void
    var onOpenEnergy: () -> Void

    @State private var dragged: KCWidgetKind?
    @Environment(\.colorScheme) private var colorScheme

    /// Pinned like the Fitness app's Activity rings card.
    static let pinnedKind: KCWidgetKind = .hero

    private var removable: [KCWidgetItem] {
        layout.items.filter { $0.enabled && $0.module != Self.pinnedKind }
    }

    private var boardData: KCWidgetBoardData {
        KCWidgetBoardData(
            snapshot: snapshot,
            energySummary: model.energySummary,
            energyAnalytics: model.energyAnalytics,
            isOnline: model.isOnline,
            batteryByPort: model.pdStatus.compactMapValues(\.batteryFraction),
            strategy: model.strategy,
            thermal: model.thermal,
            busyPorts: model.busyPorts
        )
    }

    private var actions: KCWidgetBoardActions {
        KCWidgetBoardActions(
            onSelectPort: { port in onSelectPort(port) },
            onSetThermal: { value in Task { await model.setThermal(value) } },
            onOpenAnalytics: { onOpenEnergy() },
            onOpenPower: { model.showsPowerDetail = true }
        )
    }

    var body: some View {
        let rows = KCWidgetLayoutStore(platform: .phone, preset: removable).packedRows(columns: 2)
        Grid(horizontalSpacing: 12, verticalSpacing: 14) {
            // Zero-height sizing row: gives both columns equal width.
            GridRow {
                Color.clear.frame(height: 0)
                Color.clear.frame(height: 0)
            }
            GridRow {
                card(Self.pinnedKind, .wide)
                    .opacity(isEditing ? 0.55 : 1)
                    .allowsHitTesting(!isEditing)
                    .gridCellColumns(2)
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIndex, row in
                GridRow(alignment: .top) {
                    ForEach(Array(row.enumerated()), id: \.element.id) { column, item in
                        removableCard(item, index: rowIndex * 2 + column)
                            .gridCellColumns(item.span.columns)
                    }
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.86), value: layout.items)
    }

    /// Power cards (car gauge) open the full-screen live chart when tapped.
    private static let opensPowerDetail: Set<KCWidgetKind> = [.hero, .powerRing]

    @ViewBuilder
    private func card(_ kind: KCWidgetKind, _ span: KCWidgetSpan) -> some View {
        let tile = KCWidgetTileContent(kind: kind, span: span, platform: .phone, data: boardData, actions: actions)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: span == .compact ? 156 : nil, alignment: .topLeading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KCStyle.cardBackground(for: colorScheme)))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
        if Self.opensPowerDetail.contains(kind) && !isEditing {
            tile
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "arrow.up.left.and.arrow.down.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .padding(12)
                        .accessibilityHidden(true)
                }
                .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .onTapGesture {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    model.showsPowerDetail = true
                }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Opens the full-screen live power chart")
        } else {
            tile
        }
    }

    private func removableCard(_ item: KCWidgetItem, index: Int) -> some View {
        let isDragged = dragged == item.module
        return card(item.module, item.span)
            .allowsHitTesting(!isEditing)
            .overlay(alignment: .topLeading) {
                if isEditing {
                    NativeRemoveBadge {
                        UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
                            layout.toggle(item.module)
                        }
                    }
                    .offset(x: -6, y: -8)
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .modifier(NativeJiggle(active: isEditing && !isDragged, isWide: item.span == .wide, index: index))
            .opacity(isDragged ? 0.35 : 1)
            .onDrag {
                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                if !isEditing {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) { isEditing = true }
                }
                dragged = item.module
                return NSItemProvider(object: item.module.rawValue as NSString)
            }
            .onDrop(of: [UTType.text], delegate: BoardReorderDropDelegate(target: item.module, dragged: $dragged, layout: layout))
    }
}

/// "Add Cards to Overview" gallery, opened from the edit-mode "+" like the Fitness app.
struct CardGallerySheet: View {
    @ObservedObject var layout: KCWidgetLayoutStore
    let data: KCWidgetBoardData
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    private var available: [KCWidgetDescriptor] {
        KCWidgetRegistry.all.filter { $0.kind != OverviewBoard.pinnedKind && !layout.isEnabled($0.kind) }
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
                            add(descriptor.kind)
                        } label: {
                            VStack(spacing: 10) {
                                KCWidgetTileContent(kind: descriptor.kind, span: span, platform: .phone, data: data)
                                    .padding(14)
                                    .frame(maxWidth: span == .compact ? 200 : .infinity,
                                           minHeight: span == .compact ? 156 : nil, alignment: .topLeading)
                                    .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(KCStyle.cardBackground(for: colorScheme)))
                                    .allowsHitTesting(false)
                                Text(descriptor.summary)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                            // The preview ignores touches (its own controls must not fire here),
                            // so the whole card needs an explicit hit shape for the Add button.
                            .contentShape(Rectangle())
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

    private func add(_ kind: KCWidgetKind) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
            layout.toggle(kind)
            // New cards land right below the pinned hero, like the Fitness app.
            // (Only when it currently sits after that card; moveItem inserts at the target's index.)
            if let first = layout.items.first(where: { $0.enabled && $0.module != OverviewBoard.pinnedKind && $0.module != kind }),
               let from = layout.items.firstIndex(where: { $0.module == kind }),
               let to = layout.items.firstIndex(where: { $0.module == first.module }),
               from > to {
                layout.moveItem(kind, before: first.module)
            }
        }
        dismiss()
    }
}
