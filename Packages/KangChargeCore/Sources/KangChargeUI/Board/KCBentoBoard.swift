import SwiftUI
import UniformTypeIdentifiers
import KangChargeCore
#if canImport(UIKit) && !os(watchOS)
import UIKit
#endif

/// Light haptic tick on iPhone; no-op elsewhere.
@MainActor
func kcHaptic(_ intensity: CGFloat = 0.6) {
    #if os(iOS)
    UIImpactFeedbackGenerator(style: .medium).impactOccurred(intensity: intensity)
    #endif
}

/// Matte card surface + edit-mode affordances (remove badge, resize handle) for one Bento tile.
public struct KCWidgetTile: View {
    public let item: KCWidgetItem
    public let platform: KCWidgetPlatform
    public let data: KCWidgetBoardData
    public var actions: KCWidgetBoardActions
    public var isEditing: Bool
    public var darkOLED: Bool
    public var onRemove: () -> Void
    public var onToggleSpan: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    public init(
        item: KCWidgetItem,
        platform: KCWidgetPlatform,
        data: KCWidgetBoardData,
        actions: KCWidgetBoardActions = .init(),
        isEditing: Bool = false,
        darkOLED: Bool = false,
        onRemove: @escaping () -> Void = {},
        onToggleSpan: @escaping () -> Void = {}
    ) {
        self.item = item
        self.platform = platform
        self.data = data
        self.actions = actions
        self.isEditing = isEditing
        self.darkOLED = darkOLED
        self.onRemove = onRemove
        self.onToggleSpan = onToggleSpan
    }

    private var descriptor: KCWidgetDescriptor { KCWidgetRegistry.descriptor(for: item.module) }
    private var corner: CGFloat { platform == .mac ? 16 : 20 }
    private var background: Color { darkOLED ? Color(white: 0.085) : KCStyle.cardBackground(for: colorScheme) }
    private var border: Color { darkOLED ? Color.white.opacity(0.10) : Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.06) }

    public var body: some View {
        ZStack(alignment: .topLeading) {
            KCWidgetTileContent(kind: item.module, span: item.span, platform: platform, data: data, actions: actions)
                .allowsHitTesting(!isEditing)
                .padding(platform == .mac ? 16 : 14)
                .frame(maxWidth: .infinity, minHeight: item.span == .compact ? (platform == .mac ? 150 : 156) : nil, maxHeight: .infinity, alignment: .topLeading)
                .background(RoundedRectangle(cornerRadius: corner, style: .continuous).fill(background))
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(isEditing ? KCStyle.accent.opacity(0.45) : border, lineWidth: isEditing ? 1.2 : 0.75)
                )

            if isEditing {
                Button(action: { kcHaptic(); onRemove() }) {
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
                .help(String(localized: "Remove widget", bundle: .module))
                .offset(x: -7, y: -7)

                if descriptor.supportsResize(on: platform) {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            Button(action: { kcHaptic(0.4); onToggleSpan() }) {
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
    }
}

/// Adaptive Bento board: free-composition matte tiles on the bottom layer.
/// Columns adapt to width (macOS 1–3, iPhone 2/iPad 3); drag tiles to reorder while editing.
public struct KCBentoBoard: View {
    @ObservedObject public var layout: KCWidgetLayoutStore
    public let data: KCWidgetBoardData
    public var actions: KCWidgetBoardActions
    @Binding public var isEditing: Bool
    public var spacing: CGFloat
    public var columnsOverride: Int?

    @State private var dragged: KCWidgetKind?

    public init(
        layout: KCWidgetLayoutStore,
        data: KCWidgetBoardData,
        actions: KCWidgetBoardActions = .init(),
        isEditing: Binding<Bool> = .constant(false),
        spacing: CGFloat = 14,
        columns: Int? = nil
    ) {
        self.layout = layout
        self.data = data
        self.actions = actions
        self._isEditing = isEditing
        self.spacing = spacing
        self.columnsOverride = columns
    }

    private var gridLayout: KCBentoGridLayout {
        if let columnsOverride { return KCBentoGridLayout(columns: columnsOverride, spacing: spacing) }
        return KCBentoGridLayout(adaptiveFor: layout.platform, spacing: spacing)
    }

    public var body: some View {
        gridLayout {
            ForEach(layout.visibleItems) { item in
                tile(item)
                    .bentoSpan(item.span.columns)
            }
        }
        .animation(.spring(response: 0.34, dampingFraction: 0.82), value: layout.items)
    }

    @ViewBuilder
    private func tile(_ item: KCWidgetItem) -> some View {
        let base = KCWidgetTile(
            item: item,
            platform: layout.platform,
            data: data,
            actions: actions,
            isEditing: isEditing,
            onRemove: { layout.toggle(item.module) },
            onToggleSpan: { layout.toggleSpan(item.module) }
        )
        .opacity(dragged == item.module ? 0.35 : 1)
        .scaleEffect(dragged == item.module ? 0.97 : 1)

        #if os(watchOS)
        base
        #else
        base
            .onDrag {
                kcHaptic()
                if !isEditing { withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) { isEditing = true } }
                dragged = item.module
                return NSItemProvider(object: item.module.rawValue as NSString)
            }
            .onDrop(of: [UTType.text], delegate: KCBentoReorderDelegate(target: item.module, dragged: $dragged, layout: layout))
        #endif
    }
}

#if !os(watchOS)
private struct KCBentoReorderDelegate: DropDelegate {
    let target: KCWidgetKind
    @Binding var dragged: KCWidgetKind?
    let layout: KCWidgetLayoutStore

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged != target else { return }
        Task { @MainActor in layout.moveItem(dragged, before: target) }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? { DropProposal(operation: .move) }

    func performDrop(info: DropInfo) -> Bool {
        dragged = nil
        return true
    }
}
#endif
