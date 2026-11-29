import SwiftUI
import Charts
import UIKit
import UniformTypeIdentifiers
import KangChargeCore
import KangChargeUI

/// Authentic iOS SpringBoard-style organic jiggle (staggered rotation + subtle XY micro-bounce).
/// Powered by TimelineView so it animates smoothly in both Xcode Live Previews and real devices.
private struct SpringBoardJiggle: ViewModifier {
    let active: Bool
    let isCompact: Bool
    let seed: Int

    func body(content: Content) -> some View {
        let freq = 22.0 + Double(seed % 5) * 1.4
        let phase = Double(seed) * 1.37
        let maxAngle = isCompact ? 1.55 : 0.72
        let maxOffset = isCompact ? 0.9 : 0.55

        TimelineView(.animation(paused: !active)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let angle = active ? sin(t * freq + phase) * maxAngle : 0
            let dx = active ? cos(t * (freq * 0.85) + phase) * maxOffset : 0
            let dy = active ? sin(t * (freq * 1.15) + phase * 0.7) * maxOffset : 0

            content
                .rotationEffect(.degrees(angle))
                .offset(x: dx, y: dy)
                .animation(.spring(response: 0.24, dampingFraction: 0.82), value: active)
        }
    }
}

/// Live SpringBoard-style DropDelegate: triggers immediate auto-reflow + haptic tick on `dropEntered`.
private struct WidgetAutoReflowDelegate: DropDelegate {
    let target: HomeModule
    @Binding var dragged: HomeModule?
    let layout: HomeLayoutStore

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged != target else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        layout.moveItem(dragged, before: target)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        dragged = nil
        return true
    }
}

/// iOS Home-Screen-style modular widget board supporting 1x1 square & 2x1 full-width tiles,
/// SpringBoard jiggle animation, tactile haptic feedback, live auto-reflow drag-and-drop, and Widget Gallery.
struct WidgetBoardCanvas: View {
    @EnvironmentObject var model: AppModel
    @ObservedObject var layout: HomeLayoutStore
    @Binding var isEditing: Bool
    @Binding var showingGallery: Bool
    let snapshot: ChargerSnapshot
    let onSelectPort: (PortSnapshot) -> Void
    let onRequestTurnOff: (PortSnapshot) -> Void
    var darkOLED: Bool = false

    @Environment(\.colorScheme) var colorScheme
    @State var draggedModule: HomeModule?

    var tileBackground: Color {
        darkOLED ? Color(white: 0.085) : KCStyle.cardBackground(for: colorScheme)
    }

    var tileBorder: Color {
        darkOLED ? Color.white.opacity(0.10) : Color.primary.opacity(0.06)
    }

    var body: some View {
        let rows = layout.packedRows()
        VStack(spacing: 12) {
            ForEach(Array(rows.enumerated()), id: \.offset) { rowIdx, row in
                HStack(alignment: .top, spacing: 12) {
                    ForEach(Array(row.enumerated()), id: \.element.id) { colIdx, item in
                        let seed = rowIdx * 3 + colIdx + item.module.rawValue.count
                        let isDragged = draggedModule == item.module
                        widgetTile(item, seed: seed)
                            .frame(maxWidth: .infinity)
                            .opacity(isDragged ? 0.35 : 1.0)
                            .scaleEffect(isDragged ? 0.96 : 1.0)
                            .onDrag {
                                UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                                if !isEditing {
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        isEditing = true
                                    }
                                }
                                draggedModule = item.module
                                return NSItemProvider(object: item.module.rawValue as NSString)
                            }
                            .onDrop(
                                of: [UTType.text],
                                delegate: WidgetAutoReflowDelegate(
                                    target: item.module,
                                    dragged: $draggedModule,
                                    layout: layout
                                )
                            )
                    }
                    if row.count == 1 && row[0].span == .compact {
                        // Empty half-slot invite in Edit Mode
                        if isEditing {
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                showingGallery = true
                            } label: {
                                VStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.title2)
                                        .foregroundStyle(KCStyle.accent)
                                    Text("Add Widget")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, minHeight: 156)
                                .background(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(style: StrokeStyle(lineWidth: 1.5, dash: [6, 5]))
                                        .foregroundStyle(Color.primary.opacity(0.18))
                                )
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(maxWidth: .infinity)
                        }
                    }
                }
            }
        }
        .animation(.spring(response: 0.32, dampingFraction: 0.80), value: layout.items)
    }

    @ViewBuilder
    func widgetTile(_ item: HomeModuleItem, seed: Int) -> some View {
        ZStack(alignment: .topLeading) {
            tileContent(item)
                .padding(14)
                .frame(maxWidth: .infinity, minHeight: item.span == .compact ? 156 : nil, alignment: .topLeading)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(tileBackground)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(isEditing ? KCStyle.accent.opacity(0.45) : tileBorder, lineWidth: isEditing ? 1.2 : 0.75)
                )
                .onLongPressGesture(minimumDuration: 0.4) {
                    if !isEditing {
                        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditing = true
                        }
                    }
                }

            if isEditing {
                // iOS 18/26-style frosted minus badge at top-left
                Button {
                    UIImpactFeedbackGenerator(style: .rigid).impactOccurred()
                    layout.toggle(item.module)
                } label: {
                    ZStack {
                        Circle()
                            .fill(.ultraThinMaterial)
                            .overlay(Circle().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8))
                            .frame(width: 24, height: 24)
                        Capsule()
                            .fill(Color.primary.opacity(0.85))
                            .frame(width: 11, height: 2.2)
                    }
                    .shadow(color: .black.opacity(0.22), radius: 3, y: 1)
                }
                .buttonStyle(.plain)
                .offset(x: -7, y: -7)

                // iOS 18/26-style subtle corner resize handle at bottom-right for resizable tiles
                if item.module.supportsCompact {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button {
                                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                                layout.toggleSpan(item.module)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: item.span == .compact ? "arrow.up.left.and.arrow.down.right" : "arrow.down.right.and.arrow.up.left")
                                        .font(.system(size: 9.5, weight: .bold))
                                    Text(item.span == .compact ? "1×1" : "2×1")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.ultraThinMaterial, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.white.opacity(0.35), lineWidth: 0.8))
                                .shadow(color: .black.opacity(0.2), radius: 3, y: 1)
                            }
                            .buttonStyle(.plain)
                            .padding(8)
                        }
                    }
                }
            }
        }
        .modifier(SpringBoardJiggle(active: isEditing && draggedModule != item.module, isCompact: item.span == .compact, seed: seed))
    }

    @ViewBuilder
    func tileContent(_ item: HomeModuleItem) -> some View {
        switch item.module {
        case .powerRing:
            compactPowerRing
        case .todayEnergy:
            compactTodayEnergy
        case .hero:
            wideHero
        case .ports:
            widePorts
        case .heatmap:
            wideHeatmap
        case .equivalents:
            if item.span == .compact {
                compactEquivalent
            } else {
                EnergyEquivalentsCard(totalWattHours: model.energySummary.totalWattHours)
            }
        case .portDonut:
            PortEnergyDonutChart(shares: model.energyAnalytics.portShares)
        case .rhythm:
            EnergyTimePatternChart(analytics: model.energyAnalytics)
        case .controls:
            wideControls
        }
    }
}
