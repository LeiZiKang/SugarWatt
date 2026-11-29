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
                    Text(String(localized: "Active"))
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
                    Text(String(localized: "Charging Mode"))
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
                                                Text(String(localized: "Reconnects"))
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
                                    Text(String(localized: "Ports will briefly reconnect."))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                    Button(String(localized: "Cancel")) { pendingConfirm = nil }
                                        .buttonStyle(.bordered)
                                        .controlSize(.mini)
                                    Button(String(localized: "Switch")) {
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
            .help(String(localized: "Click to toggle thermal policy"))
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
                Text(String(localized: "Switch to \(strategy.localizedName)?"))
                    .font(.callout.weight(.semibold))
            }
            Text(strategy.localizedSummary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Spacer()
                Button(String(localized: "Cancel"), action: onCancel)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                Button(String(localized: "Switch Mode"), action: onConfirm)
                    .buttonStyle(.borderedProminent)
                    .tint(KCStyle.accent)
                    .controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 260)
    }
}

#Preview("Floating Dock · Mode Options") {
    FloatingDockPlayground()
}
