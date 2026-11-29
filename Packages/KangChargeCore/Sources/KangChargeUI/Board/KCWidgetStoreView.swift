import SwiftUI
import KangChargeCore

#if !os(watchOS)

/// Cross-platform Widget Store: add / remove, resize (1×1 · 2×1), and reorder board widgets.
/// Every widget registered in `KCWidgetRegistry` appears here automatically.
public struct KCWidgetStoreView: View {
    @ObservedObject public var layout: KCWidgetLayoutStore
    @Binding public var isEditingBoard: Bool
    public var onDone: (() -> Void)?

    @Environment(\.colorScheme) private var colorScheme

    public init(layout: KCWidgetLayoutStore, isEditingBoard: Binding<Bool> = .constant(false), onDone: (() -> Void)? = nil) {
        self.layout = layout
        self._isEditingBoard = isEditingBoard
        self.onDone = onDone
    }

    public var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.5)
            List {
                ForEach(layout.items) { item in
                    row(item)
                        .listRowSeparator(.hidden)
                }
                .onMove(perform: layout.move)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            #endif
            Divider().opacity(0.5)
            footer
        }
        .background(KCStyle.canvasBackground(for: colorScheme))
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(String(localized: "Widget Store", bundle: .module))
                    .font(.headline)
                Text(String(localized: "\(layout.items.filter(\.enabled).count) of \(layout.items.count) on your board · drag to reorder", bundle: .module))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if let onDone {
                Button(String(localized: "Done", bundle: .module), action: onDone)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func row(_ item: KCWidgetItem) -> some View {
        let descriptor = KCWidgetRegistry.descriptor(for: item.module)
        return HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(item.enabled ? KCStyle.accent.opacity(0.14) : Color.primary.opacity(0.05))
                Image(systemName: descriptor.symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(item.enabled ? KCStyle.accent : .secondary)
            }
            .frame(width: 34, height: 34)

            VStack(alignment: .leading, spacing: 2) {
                Text(descriptor.title)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(item.enabled ? .primary : .secondary)
                Text(descriptor.summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 8)

            if descriptor.supportsResize(on: layout.platform), item.enabled {
                Button { layout.toggleSpan(item.module) } label: {
                    Text(item.span == .compact ? "1×1" : "2×1")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(Color.primary.opacity(0.07)))
                }
                .buttonStyle(.plain)
                .help(String(localized: "Toggle 1×1 / 2×1", bundle: .module))
            }

            Button { layout.toggle(item.module) } label: {
                Image(systemName: item.enabled ? "checkmark.circle.fill" : "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(item.enabled ? KCStyle.charging : KCStyle.accent)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .help(item.enabled ? String(localized: "Remove from board", bundle: .module) : String(localized: "Add to board", bundle: .module))
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var footer: some View {
        HStack {
            Button(role: .destructive) { layout.reset() } label: {
                Label(String(localized: "Reset Layout", bundle: .module), systemImage: "arrow.counterclockwise")
            }
            .buttonStyle(.borderless)
            Spacer()
            Toggle(isOn: $isEditingBoard) {
                Label(String(localized: "Edit on Board", bundle: .module), systemImage: "square.grid.2x2")
            }
            .toggleStyle(.button)
        }
        .font(.callout)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

#Preview("Widget Store · mac") {
    KCWidgetStoreView(layout: KCWidgetLayoutStore(platform: .mac, inMemory: true), onDone: {})
        .frame(width: 400, height: 560)
}
#endif
