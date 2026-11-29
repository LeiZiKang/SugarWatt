import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - v2.2 Bento Overview Prototype (Xcode Live Previews)
// Matte Bento canvas (Read) + split glass dock (Act): [Mode Capsule] + [Refresh | + Widget Store | Settings].

@MainActor
private func bentoWindow(
    width: CGFloat = 1320,
    height: CGFloat = 860,
    storeOpen: Bool = false,
    editing: Bool = false
) -> some View {
    DashboardView(bentoOverview: true, storeOpen: storeOpen, editingBoard: editing)
        .environmentObject(ChargerStore(previewDemo: true))
        .environmentObject(AppVisibility.shared)
        .environmentObject(UpdateChecker.shared)
        .frame(width: width, height: height)
}

#Preview("Bento 1 · 3 Columns · Light") {
    bentoWindow()
        .preferredColorScheme(.light)
}

#Preview("Bento 2 · 3 Columns · Dark") {
    bentoWindow()
        .preferredColorScheme(.dark)
}

#Preview("Bento 3 · Narrow 2 Columns") {
    bentoWindow(width: 1000, height: 860)
        .preferredColorScheme(.dark)
}

#Preview("Bento 4 · Widget Store Open") {
    bentoWindow(storeOpen: true)
        .preferredColorScheme(.dark)
}

#Preview("Bento 5 · Edit Mode (drag · − · 1×1/2×1)") {
    bentoWindow(editing: true)
        .preferredColorScheme(.light)
}
