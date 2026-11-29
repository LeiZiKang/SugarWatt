import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - iOS 26 Phone-Style Companion Floating Utility Dock (Refresh + Settings)

struct FloatingUtilityDock: View {
    private enum HoverTarget: Equatable {
        case refresh
        case settings
    }

    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered: HoverTarget?
    @State private var spinTurns: Double = 0

    var body: some View {
        HStack(spacing: 4) {
            Button {
                withAnimation(.easeInOut(duration: 0.55)) {
                    spinTurns += 1
                }
                Task { await store.refreshAll() }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(hovered == .refresh ? .primary : .secondary)
                    .rotationEffect(.degrees(360 * spinTurns))
                    .frame(width: 30, height: 30)
                    .background {
                        if hovered == .refresh {
                            Circle().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.07))
                        }
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .keyboardShortcut("r", modifiers: .command)
            .onHover { over in
                hovered = over ? .refresh : (hovered == .refresh ? nil : hovered)
            }
            .accessibilityLabel(L("Refresh", "刷新"))

            Divider()
                .frame(height: 14)
                .opacity(0.6)

            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(hovered == .settings ? .primary : .secondary)
                    .frame(width: 30, height: 30)
                    .background {
                        if hovered == .settings {
                            Circle().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.07))
                        }
                    }
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .onHover { over in
                hovered = over ? .settings : (hovered == .settings ? nil : hovered)
            }
            .accessibilityLabel(L("Settings", "设置"))
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 5)
        .frame(height: 40)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
        .overlay(alignment: .top) {
            if let hovered {
                HStack(spacing: 6) {
                    Text(hovered == .refresh ? L("Refresh", "刷新") : L("Settings", "设置"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(hovered == .refresh ? "⌘R" : "⌘,")
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(
                            RoundedRectangle(cornerRadius: 4, style: .continuous)
                                .fill(Color.primary.opacity(0.08))
                        )
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
                )
                .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                .fixedSize()
                .offset(y: -42)
                .allowsHitTesting(false)
                .transition(.opacity.combined(with: .offset(y: 4)))
            }
        }
        .animation(.easeOut(duration: 0.14), value: hovered)
    }
}
