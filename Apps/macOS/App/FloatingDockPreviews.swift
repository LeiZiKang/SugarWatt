import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - macOS Floating Control Dock Redesign Playground (Options A / B / C)

/// Interactive comparison workbench for redesigning the macOS bottom FloatingControlBar.
/// Addresses two issues in the previous dock:
/// 1. All 5 charging modes (including Small Appliance & C1 Only) are now accessible.
/// 2. Active charging mode is unmistakably distinguished from selectable modes and thermal policy.
private struct FloatingDockPlayground: View {
    @StateObject private var store: ChargerStore = {
        let s = ChargerStore(previewDemo: true)
        s.lastStrategy = .usbA // Start in Small Appliance to mirror the reported scenario
        return s
    }()
    @State private var dark = true

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            // Top bar with theme toggle and current state readout
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Floating Control Dock · Redesign Options")
                        .font(.title3.weight(.semibold))
                    Text("Click any mode or thermal chip to test switching. Small Appliance & C1 Only show inline confirmation.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Button("Set Small Appliance") { store.lastStrategy = .usbA }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    Button(dark ? "Light Mode" : "Dark Mode") { dark.toggle() }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                }
            }

            Divider().opacity(0.5)

            // Option A
            dockShowcaseSection(
                tag: "Option A",
                title: "All-5 Recessed Track + Elevated Active Pill",
                subtitle: "Every mode is always visible in a recessed pill track. The active mode pops with an accent fill + border; thermal policy sits in a distinct tinted chip."
            ) {
                DockOptionA()
            }

            // Option B
            dockShowcaseSection(
                tag: "Option B",
                title: "Active Mode Anchor + Rich Popover Picker",
                subtitle: "Ultra-compact Apple Music capsule. The active mode pill is front-and-center; clicking it opens a 5-mode popover with descriptions and reconnect badges."
            ) {
                DockOptionB()
            }

            // Option C
            dockShowcaseSection(
                tag: "Option C",
                title: "Expanding Active Pill (Icon-Compact All 5)",
                subtitle: "All 5 modes are 1 click away without crowding: only the active mode expands to show its full name in an accent pill; inactive icons reveal floating labels on hover."
            ) {
                DockOptionC()
            }

            Spacer(minLength: 0)
        }
        .padding(28)
        .frame(width: 880, height: 560)
        .background(KCStyle.canvasBackground(for: dark ? .dark : .light))
        .environmentObject(store)
        .preferredColorScheme(dark ? .dark : .light)
    }

    @ViewBuilder
    private func dockShowcaseSection<Content: View>(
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

            HStack {
                Spacer()
                content()
                Spacer()
            }
            .padding(.vertical, 14)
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

// MARK: - Option A: All-5 Recessed Track + Elevated Accent Active Pill

private struct DockOptionA: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var hovered: ChargingStrategy?
    @State private var confirming: ChargingStrategy?

    private var currentStrategy: ChargingStrategy { store.lastStrategy ?? .fast }

    var body: some View {
        HStack(spacing: 12) {
            // Left: Live power readout (no duplicate mode text)
            DockPowerBadge()

            Divider().frame(height: 16)

            // Center: All 5 charging modes in a recessed track
            HStack(spacing: 3) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    let isActive = currentStrategy == strategy
                    let isHovered = hovered == strategy
                    Button {
                        if strategy == currentStrategy { return }
                        if strategy.needsConfirmation { confirming = strategy }
                        else { store.setStrategy(strategy) }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: strategy.symbol)
                                .font(.system(size: 11, weight: isActive ? .semibold : .regular))
                                .foregroundStyle(isActive ? KCStyle.accent : .secondary)
                            Text(shortLabel(for: strategy))
                                .font(.caption.weight(isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? .primary : .secondary)
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(KCStyle.accent.opacity(colorScheme == .dark ? 0.22 : 0.14))
                                    .overlay(
                                        Capsule().strokeBorder(KCStyle.accent.opacity(0.55), lineWidth: 1)
                                    )
                            } else if isHovered {
                                Capsule().fill(Color.primary.opacity(0.07))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .onHover { over in hovered = over ? strategy : (hovered == strategy ? nil : hovered) }
                    .popover(isPresented: Binding(
                        get: { confirming == strategy },
                        set: { if !$0 { confirming = nil } }
                    ), arrowEdge: .top) {
                        DockConfirmPopover(strategy: strategy) {
                            store.setStrategy(strategy)
                            confirming = nil
                        } onCancel: {
                            confirming = nil
                        }
                    }
                }
            }
            .padding(3)
            .background(
                Capsule().fill(Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.045))
            )

            Divider().frame(height: 16)

            // Right: Distinct thermal policy chip
            DockThermalChip()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
        .animation(.spring(response: 0.24, dampingFraction: 0.82), value: currentStrategy)
    }

    private func shortLabel(for strategy: ChargingStrategy) -> String {
        if Locale.kcPrefersChinese { return strategy.localizedName }
        switch strategy {
        case .usbA: return "Low-Draw"
        default: return strategy.localizedName
        }
    }
}

// MARK: - Option B: Active Mode Anchor + Rich 5-Mode Popover

private struct DockOptionB: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    @State private var showPicker = false
    @State private var pendingConfirm: ChargingStrategy?

    private var currentStrategy: ChargingStrategy { store.lastStrategy ?? .fast }

    var body: some View {
        HStack(spacing: 12) {
            DockPowerBadge()

            Divider().frame(height: 16)

            // Center: Prominent active mode anchor button
            Button {
                pendingConfirm = nil
                showPicker.toggle()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: currentStrategy.symbol)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(KCStyle.accent)
                    Text(currentStrategy.localizedName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.primary)
                    Text(L("Active", "当前"))
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundStyle(KCStyle.accent)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(KCStyle.accent.opacity(0.15)))
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 5.5)
                .background(
                    Capsule()
                        .fill(KCStyle.accent.opacity(colorScheme == .dark ? 0.16 : 0.10))
                        .overlay(Capsule().strokeBorder(KCStyle.accent.opacity(0.35), lineWidth: 0.85))
                )
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showPicker, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("Charging Mode", "切换充电模式"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.top, 2)

                    ForEach(ChargingStrategy.allCases) { strategy in
                        let isActive = currentStrategy == strategy
                        let isPending = pendingConfirm == strategy
                        VStack(alignment: .leading, spacing: 6) {
                            Button {
                                if isActive { showPicker = false; return }
                                if strategy.needsConfirmation {
                                    withAnimation(.easeInOut(duration: 0.18)) { pendingConfirm = strategy }
                                } else {
                                    store.setStrategy(strategy)
                                    showPicker = false
                                }
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: strategy.symbol)
                                        .font(.system(size: 13, weight: .medium))
                                        .foregroundStyle(isActive ? KCStyle.accent : .secondary)
                                        .frame(width: 20)
                                    VStack(alignment: .leading, spacing: 1) {
                                        HStack(spacing: 5) {
                                            Text(strategy.localizedName)
                                                .font(.callout.weight(isActive ? .semibold : .medium))
                                                .foregroundStyle(.primary)
                                            if strategy.needsConfirmation {
                                                Text(L("Reconnects", "断电重连"))
                                                    .font(.system(size: 9, weight: .medium))
                                                    .foregroundStyle(KCStyle.caution)
                                                    .padding(.horizontal, 5)
                                                    .padding(.vertical, 1)
                                                    .background(Capsule().fill(KCStyle.caution.opacity(0.14)))
                                            }
                                        }
                                        Text(strategy.localizedSummary)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                            .lineLimit(2)
                                    }
                                    Spacer(minLength: 8)
                                    if isActive {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(KCStyle.accent)
                                    }
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 7)
                                .background(
                                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(isActive ? KCStyle.accent.opacity(0.12) : Color.primary.opacity(0.03))
                                )
                            }
                            .buttonStyle(.plain)

                            if isPending {
                                HStack(spacing: 8) {
                                    Text(L("Ports will briefly reconnect.", "切换将短暂断电重连。"))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Button(L("Cancel", "取消")) { pendingConfirm = nil }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    Button(L("Switch", "确认")) {
                                        store.setStrategy(strategy)
                                        pendingConfirm = nil
                                        showPicker = false
                                    }
                                    .buttonStyle(.borderedProminent)
                                    .tint(KCStyle.accent)
                                    .controlSize(.mini)
                                }
                                .padding(.horizontal, 10)
                                .padding(.bottom, 4)
                            }
                        }
                    }
                }
                .padding(12)
                .frame(width: 310)
            }

            Divider().frame(height: 16)

            DockThermalChip()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
    }
}

// MARK: - Option C: Expanding Active Pill (All 5 Modes, Zero Clutter)

private struct DockOptionC: View {
    @EnvironmentObject private var store: ChargerStore
    @Environment(\.colorScheme) private var colorScheme
    @Namespace private var activePillNS
    @State private var hovered: ChargingStrategy?
    @State private var confirming: ChargingStrategy?

    private var currentStrategy: ChargingStrategy { store.lastStrategy ?? .fast }

    var body: some View {
        HStack(spacing: 12) {
            DockPowerBadge()

            Divider().frame(height: 16)

            // Center: All 5 modes — only active expands with full label; inactive icons show instant hover tooltip
            HStack(spacing: 4) {
                ForEach(ChargingStrategy.allCases) { strategy in
                    let isActive = currentStrategy == strategy
                    let isHovered = hovered == strategy
                    Button {
                        if isActive { return }
                        if strategy.needsConfirmation { confirming = strategy }
                        else { store.setStrategy(strategy) }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: strategy.symbol)
                                .font(.system(size: 11.5, weight: isActive ? .semibold : .medium))
                                .foregroundStyle(isActive ? Color.white : (isHovered ? .primary : .secondary))
                            if isActive {
                                Text(strategy.localizedName)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                    .transition(.opacity.combined(with: .scale(scale: 0.92)))
                            }
                        }
                        .padding(.horizontal, isActive ? 11 : 8)
                        .padding(.vertical, 5.5)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(KCStyle.accent)
                                    .matchedGeometryEffect(id: "activeModePill", in: activePillNS)
                            } else if isHovered {
                                Capsule().fill(Color.primary.opacity(0.09))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .onHover { over in hovered = over ? strategy : (hovered == strategy ? nil : hovered) }
                    .overlay(alignment: .top) {
                        if isHovered && !isActive {
                            Text(strategy.localizedName)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .fixedSize()
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(.regularMaterial, in: Capsule())
                                .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
                                .shadow(color: .black.opacity(0.18), radius: 6, y: 2)
                                .offset(y: -30)
                                .allowsHitTesting(false)
                                .transition(.opacity.combined(with: .offset(y: 4)))
                        }
                    }
                    .popover(isPresented: Binding(
                        get: { confirming == strategy },
                        set: { if !$0 { confirming = nil } }
                    ), arrowEdge: .top) {
                        DockConfirmPopover(strategy: strategy) {
                            store.setStrategy(strategy)
                            confirming = nil
                        } onCancel: {
                            confirming = nil
                        }
                    }
                }
            }
            .padding(3)
            .background(
                Capsule().fill(Color.primary.opacity(colorScheme == .dark ? 0.06 : 0.045))
            )

            Divider().frame(height: 16)

            DockThermalChip()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.14), radius: 16, y: 6)
        .animation(.spring(response: 0.28, dampingFraction: 0.84), value: currentStrategy)
        .animation(.easeOut(duration: 0.14), value: hovered)
    }
}

// MARK: - Shared Dock Subcomponents

private struct DockPowerBadge: View {
    @EnvironmentObject private var store: ChargerStore

    var body: some View {
        HStack(spacing: 7) {
            StatusDot(connection: store.connection)
            Text("\(KCFormat.watts(store.totalPower)) W")
                .font(.callout.weight(.semibold))
                .monospacedDigit()
        }
    }
}

private struct DockThermalChip: View {
    @EnvironmentObject private var store: ChargerStore

    var body: some View {
        if let thermal = store.temperatureMode {
            let tint: Color = thermal == .power ? Color.orange : Color.cyan
            Button {
                store.setTemperature(thermal == .power ? .temperature : .power)
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: thermal.symbol)
                        .font(.system(size: 10.5, weight: .semibold))
                    Text(thermal.localizedName)
                        .font(.caption2.weight(.semibold))
                }
                .foregroundStyle(tint)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(tint.opacity(0.12))
                        .overlay(Capsule().strokeBorder(tint.opacity(0.28), lineWidth: 0.75))
                )
            }
            .buttonStyle(.plain)
            .help(L("Click to toggle thermal policy", "点击切换温控优先策略"))
        }
    }
}

private struct DockConfirmPopover: View {
    let strategy: ChargingStrategy
    let onConfirm: () -> Void
    let onCancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Image(systemName: strategy.symbol)
                    .foregroundStyle(KCStyle.accent)
                Text(L("Switch to \(strategy.localizedName)?", "切换到「\(strategy.localizedName)」？"))
                    .font(.callout.weight(.semibold))
            }
            Text(strategy.localizedSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(L("Cancel", "取消"), action: onCancel)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button(L("Switch Mode", "确认切换"), action: onConfirm)
                    .buttonStyle(.borderedProminent)
                    .tint(KCStyle.accent)
                    .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 260)
    }
}

// MARK: - Split Floating Dock Playground (iOS 26 Phone-Style Companion Utility Pill)

private enum SplitDockVariant: String, CaseIterable, Identifiable {
    case pairedCapsule = "Option A · Paired Capsule"
    case twinOrbs = "Option B · Twin Orbs"
    case edgeAnchored = "Option C · Corner Split"

    var id: String { rawValue }
}

private enum UtilityHoverTarget: Equatable {
    case refresh
    case settings
}

/// Interactive companion utility pill matching `FloatingControlBar` height, material, border, and shadow.
private struct PreviewUtilityDock: View {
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
            Text(target == .refresh ? L("Refresh", "刷新") : L("Settings", "设置"))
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

/// Full-window contextual preview showing the clean top-right titlebar + live A/B/C split dock at the bottom.
private struct SplitDockFullWindowPreview: View {
    @StateObject private var store = ChargerStore(previewDemo: true)
    @State private var variant: SplitDockVariant = .pairedCapsule
    @State private var isRefreshing = false
    @State private var statusBanner: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            OverviewCanvas(onSelectPort: { _ in })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(KCStyle.canvasBackground(for: .dark))

            LinearGradient(
                colors: [
                    KCStyle.canvasBackground(for: .dark).opacity(0),
                    KCStyle.canvasBackground(for: .dark).opacity(0.88),
                    KCStyle.canvasBackground(for: .dark)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 86)
            .allowsHitTesting(false)

            VStack(spacing: 10) {
                if let statusBanner {
                    Text(statusBanner)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                switch variant {
                case .pairedCapsule:
                    HStack(spacing: 10) {
                        FloatingControlBar()
                        PreviewUtilityDock(
                            style: .pairedCapsule,
                            isRefreshing: isRefreshing,
                            onRefresh: { flash("Refreshed telemetry (⌘R)") },
                            onSettings: { flash("Opened Settings (⌘,)") }
                        )
                    }
                case .twinOrbs:
                    HStack(spacing: 10) {
                        FloatingControlBar()
                        PreviewUtilityDock(
                            style: .twinOrbs,
                            isRefreshing: isRefreshing,
                            onRefresh: { flash("Refreshed telemetry (⌘R)") },
                            onSettings: { flash("Opened Settings (⌘,)") }
                        )
                    }
                case .edgeAnchored:
                    ZStack {
                        FloatingControlBar()
                        HStack {
                            Spacer()
                            PreviewUtilityDock(
                                style: .pairedCapsule,
                                isRefreshing: isRefreshing,
                                onRefresh: { flash("Refreshed telemetry (⌘R)") },
                                onSettings: { flash("Opened Settings (⌘,)") }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 16)
            .padding(.horizontal, 22)
        }
        .overlay(alignment: .topTrailing) {
            Picker("Layout", selection: $variant) {
                ForEach(SplitDockVariant.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 470)
            .padding(14)
        }
        .frame(width: 980, height: 680)
        .environmentObject(store)
        .environmentObject(UpdateChecker.shared)
        .preferredColorScheme(.dark)
    }

    private func flash(_ text: String) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            statusBanner = text
        }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { statusBanner = nil }
        }
    }
}

// MARK: - Xcode Live Previews

#Preview("Split Dock · A/B/C Comparison") {
    SplitFloatingDockPlayground()
}

#Preview("Split Dock · Full Canvas") {
    SplitDockFullWindowPreview()
}

#Preview("Floating Dock · Mode Options") {
    FloatingDockPlayground()
}
