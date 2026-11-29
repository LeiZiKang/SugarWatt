import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - Split Floating Dock Playground (iOS 26 Phone-Style Companion Utility Pill)

private enum UtilityHoverTarget: Equatable {
    case refresh
    case settings
}

/// Interactive companion utility pill matching `FloatingControlBar` height, material, border, and shadow.
struct PreviewUtilityDock: View {
    enum Style {
        case pairedCapsule
        case twinOrbs
    }

    let style: Style
    let isRefreshing: Bool
    let onRefresh: () -> Void
    let onSettings: () -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered: UtilityHoverTarget?
    @State private var spinTurns: Double = 0

    var body: some View {
        Group {
            switch style {
            case .pairedCapsule:
                HStack(spacing: 4) {
                    utilityIconButton(
                        target: .refresh,
                        systemImage: "arrow.clockwise",
                        isSpinning: isRefreshing,
                        action: triggerRefresh
                    )
                    Divider()
                        .frame(height: 14)
                        .opacity(0.6)
                    utilityIconButton(
                        target: .settings,
                        systemImage: "gearshape",
                        isSpinning: false,
                        action: onSettings
                    )
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 5)
                .frame(height: 40)
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.14), radius: 16, y: 6)

            case .twinOrbs:
                HStack(spacing: 8) {
                    utilityOrbButton(
                        target: .refresh,
                        systemImage: "arrow.clockwise",
                        isSpinning: isRefreshing,
                        action: triggerRefresh
                    )
                    utilityOrbButton(
                        target: .settings,
                        systemImage: "gearshape",
                        isSpinning: false,
                        action: onSettings
                    )
                }
            }
        }
        .overlay(alignment: .top) {
            if let hovered {
                utilityHoverTip(for: hovered)
            }
        }
        .animation(.easeOut(duration: 0.14), value: hovered)
    }

    private func triggerRefresh() {
        withAnimation(.easeInOut(duration: 0.55)) {
            spinTurns += 1
        }
        onRefresh()
    }

    private func utilityIconButton(
        target: UtilityHoverTarget,
        systemImage: String,
        isSpinning: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let isHovered = hovered == target
        return Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isHovered ? .primary : .secondary)
                .rotationEffect(.degrees(isSpinning ? 360 * spinTurns : 360 * spinTurns))
                .frame(width: 30, height: 30)
                .background {
                    if isHovered {
                        Circle().fill(Color.primary.opacity(colorScheme == .dark ? 0.10 : 0.07))
                    }
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { over in
            hovered = over ? target : (hovered == target ? nil : hovered)
        }
    }

    private func utilityOrbButton(
        target: UtilityHoverTarget,
        systemImage: String,
        isSpinning: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let isHovered = hovered == target
        return Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 13.5, weight: .medium))
                .foregroundStyle(isHovered ? .primary : .secondary)
                .rotationEffect(.degrees(360 * spinTurns))
                .frame(width: 40, height: 40)
                .background(.regularMaterial, in: Circle())
                .overlay(
                    Circle()
                        .fill(isHovered ? Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.05) : .clear)
                )
                .overlay(Circle().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
                .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .onHover { over in
            hovered = over ? target : (hovered == target ? nil : hovered)
        }
    }

    private func utilityHoverTip(for target: UtilityHoverTarget) -> some View {
        HStack(spacing: 6) {
            Text(target == .refresh ? String(localized: "Refresh") : String(localized: "Settings"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
            Text(target == .refresh ? "⌘R" : "⌘,")
                .font(.system(size: 10, weight: .medium, design: .monospaced))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.primary.opacity(0.08)))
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

/// Interactive A/B/C comparison workbench for the split floating utility dock.
private struct SplitFloatingDockPlayground: View {
    @StateObject private var store = ChargerStore(previewDemo: true)
    @State private var dark = true
    @State private var hideModeBar = false
    @State private var isRefreshing = false
    @State private var lastAction: String = "Hover or click Refresh / Settings to test"

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Split Floating Dock · iOS 26 Phone Style")
                        .font(.title3.weight(.semibold))
                    Text(lastAction)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Toggle("Simulate Controls Tab (Mode Bar Hidden)", isOn: $hideModeBar)
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.caption)
                    Button(dark ? "Light Mode" : "Dark Mode") { dark.toggle() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            Divider().opacity(0.5)

            showcaseCard(
                tag: "Option A · Recommended",
                title: "Paired Utility Capsule (Next to Mode Dock)",
                subtitle: "Mirrors iOS 26 Phone's split tab bar: main mode capsule + 10pt gap + single paired [↻ | ⚙] glass capsule of identical height. Scales 1:1 to iPhone bottom bar and vertical iPhone Duo."
            ) {
                HStack(spacing: 10) {
                    if !hideModeBar {
                        FloatingControlBar()
                    }
                    PreviewUtilityDock(
                        style: .pairedCapsule,
                        isRefreshing: isRefreshing,
                        onRefresh: simulateRefresh,
                        onSettings: simulateSettings
                    )
                }
            }

            showcaseCard(
                tag: "Option B",
                title: "Twin Glass Orbs (Dual Circular Buttons)",
                subtitle: "Main mode capsule + two independent circular glass orbs [↻] [⚙]. Maximum breathing room and literal 1-to-1 echo of the circular Search orb in iOS 26 Phone."
            ) {
                HStack(spacing: 10) {
                    if !hideModeBar {
                        FloatingControlBar()
                    }
                    PreviewUtilityDock(
                        style: .twinOrbs,
                        isRefreshing: isRefreshing,
                        onRefresh: simulateRefresh,
                        onSettings: simulateSettings
                    )
                }
            }

            showcaseCard(
                tag: "Option C",
                title: "Edge-Anchored Split (Center Mode Dock + Bottom-Right Utility Pill)",
                subtitle: "Keeps the mode capsule dead-center in the canvas while anchoring [↻ | ⚙] to the bottom-right corner — directly below where the titlebar buttons used to live."
            ) {
                ZStack {
                    if !hideModeBar {
                        FloatingControlBar()
                    }
                    HStack {
                        Spacer()
                        PreviewUtilityDock(
                            style: .pairedCapsule,
                            isRefreshing: isRefreshing,
                            onRefresh: simulateRefresh,
                            onSettings: simulateSettings
                        )
                    }
                    .padding(.horizontal, 16)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(width: 980, height: 610)
        .background(KCStyle.canvasBackground(for: dark ? .dark : .light))
        .environmentObject(store)
        .preferredColorScheme(dark ? .dark : .light)
        .animation(.spring(response: 0.28, dampingFraction: 0.85), value: hideModeBar)
    }

    private func simulateRefresh() {
        isRefreshing = true
        lastAction = "Refreshed charger telemetry (⌘R)"
        Task {
            try? await Task.sleep(for: .milliseconds(550))
            isRefreshing = false
        }
    }

    private func simulateSettings() {
        lastAction = "Opened SugarWatt Settings (⌘,)"
    }

    @ViewBuilder
    private func showcaseCard<Content: View>(
        tag: String,
        title: String,
        subtitle: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(tag)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(KCStyle.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(KCStyle.accent.opacity(0.14)))
                Text(title)
                    .font(.callout.weight(.semibold))
            }
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)

            content()
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity, minHeight: 88)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Color.primary.opacity(dark ? 0.03 : 0.025))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75)
                        )
                )
        }
    }
}

#Preview("Split Dock · A/B/C Comparison") {
    SplitFloatingDockPlayground()
}
