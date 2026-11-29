import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - Split Floating Tool Island ([Refresh | + Widget Store | Settings])

struct FloatingUtilityDock: View {
    private enum HoverTarget: Equatable {
        case refresh
        case store
        case settings

        var title: String {
            switch self {
            case .refresh: return String(localized: "Refresh")
            case .store: return String(localized: "Widget Store")
            case .settings: return String(localized: "Settings")
            }
        }

        var shortcut: String {
            switch self {
            case .refresh: return "⌘R"
            case .store: return "⌘K"
            case .settings: return "⌘,"
            }
        }
    }

    /// When provided, the island shows the `+` Widget Store button bound to this state.
    var isStoreOpen: Binding<Bool>?

    @EnvironmentObject private var store: ChargerStore
    @State private var hovered: HoverTarget?
    @State private var spinTurns: Double = 0

    private func hover(_ target: HoverTarget) -> (Bool) -> Void {
        { over in hovered = over ? target : (hovered == target ? nil : hovered) }
    }

    private var divider: some View {
        Divider().frame(height: 14).opacity(0.6)
    }

    var body: some View {
        HStack(spacing: 4) {
            Button {
                withAnimation(.easeInOut(duration: 0.55)) { spinTurns += 1 }
                Task { await store.refreshAll() }
            } label: {
                KCDockIconLabel(symbol: "arrow.clockwise", isHovered: hovered == .refresh, rotation: 360 * spinTurns)
            }
            .buttonStyle(.plain)
            .keyboardShortcut("r", modifiers: .command)
            .onHover(perform: hover(.refresh))
            .accessibilityLabel(String(localized: "Refresh"))

            if let isStoreOpen {
                divider
                Button {
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.84)) { isStoreOpen.wrappedValue.toggle() }
                } label: {
                    KCDockIconLabel(symbol: "plus", isActive: isStoreOpen.wrappedValue, isHovered: hovered == .store)
                }
                .buttonStyle(.plain)
                .keyboardShortcut("k", modifiers: .command)
                .onHover(perform: hover(.store))
                .accessibilityLabel(String(localized: "Widget Store"))
            }

            divider

            SettingsLink {
                KCDockIconLabel(symbol: "gearshape", isHovered: hovered == .settings)
            }
            .buttonStyle(.plain)
            .onHover(perform: hover(.settings))
            .accessibilityLabel(String(localized: "Settings"))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .frame(height: 40)
        .kcGlassCapsule()
        .overlay(alignment: .top) {
            if let hovered, !(hovered == .store && isStoreOpen?.wrappedValue == true) {
                KCDockHoverHint(title: hovered.title, shortcut: hovered.shortcut)
                    .offset(y: -42)
                    .transition(.opacity.combined(with: .offset(y: 4)))
            }
        }
        .animation(.easeOut(duration: 0.14), value: hovered)
    }
}
