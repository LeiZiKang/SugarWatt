import SwiftUI
import KangChargeCore

// MARK: - Interactive Bento Board Playground (package-only, no app scheme needed)

private struct BentoBoardPlayground: View {
    let platform: KCWidgetPlatform
    let width: CGFloat
    var startEditing = false

    @StateObject private var layout: KCWidgetLayoutStore
    @State private var editing: Bool
    @Environment(\.colorScheme) private var colorScheme

    init(platform: KCWidgetPlatform, width: CGFloat, startEditing: Bool = false) {
        self.platform = platform
        self.width = width
        self.startEditing = startEditing
        _layout = StateObject(wrappedValue: KCWidgetLayoutStore(platform: platform, inMemory: true))
        _editing = State(initialValue: startEditing)
    }

    var body: some View {
        ScrollView {
            KCBentoBoard(layout: layout, data: .demo(), actions: .init(onSelectPort: { _ in }, onSetPortPower: { _, _ in }), isEditing: $editing)
                .padding(platform == .mac ? 24 : 16)
                .padding(.bottom, 70)
        }
        .frame(width: width, height: platform == .mac ? 760 : 820)
        .background(KCStyle.canvasBackground(for: colorScheme))
        .overlay(alignment: .bottom) {
            HStack(spacing: 8) {
                Button(editing ? "Done" : "Edit") { editing.toggle() }
                    .buttonStyle(.borderedProminent)
                    .tint(KCStyle.accent)
                Button("Reset") { layout.reset() }
                    .buttonStyle(.bordered)
            }
            .padding(10)
            .kcGlassCapsule()
            .padding(.bottom, 14)
        }
    }
}

#Preview("Bento · macOS 3 columns") {
    BentoBoardPlayground(platform: .mac, width: 1120)
}

#Preview("Bento · macOS 2 columns (narrow)") {
    BentoBoardPlayground(platform: .mac, width: 820)
        .preferredColorScheme(.dark)
}

#Preview("Bento · macOS Edit Mode") {
    BentoBoardPlayground(platform: .mac, width: 1120, startEditing: true)
}

#Preview("Bento · iPhone 2 columns") {
    BentoBoardPlayground(platform: .phone, width: 390)
}
