import SwiftUI
import UIKit
import KangChargeCore
import KangChargeUI

// MARK: - Fitness-app style board editing pieces (shared by Overview and the landscape board)

/// Card jiggle measured from the iOS Fitness app (30 fps frame analysis, 2026-11-29):
/// compact cards rotate ±0.9°, wide cards ±0.42° (same ≈1.5 pt edge travel), period ≈ 0.27 s
/// (≈ 3.75 Hz), neighbouring cards in anti-phase, plus a ≈ ±0.4 pt vertical bob.
/// No scale change and no sideways drift. Pinned cards don't jiggle.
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

/// Live drag-to-reorder: moves the dragged card in front of the card it hovers over.
struct BoardReorderDropDelegate: DropDelegate {
    let target: KCWidgetKind
    @Binding var dragged: KCWidgetKind?
    let layout: KCWidgetLayoutStore

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged != target else { return }
        UISelectionFeedbackGenerator().selectionChanged()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            layout.moveItem(dragged, before: target)
        }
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
