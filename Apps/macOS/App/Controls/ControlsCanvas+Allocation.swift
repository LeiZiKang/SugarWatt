import SwiftUI
import KangChargeCore
import KangChargeUI

extension ControlsCanvas {
    // MARK: - Temporary Power Allocation Card (Live 160W Donut Chart + Physical USB-A/C Icons)

    var hasPendingAllocationChanges: Bool {
        allocationValues != initialAllocationValues
    }

    var appliedModeLabel: String {
        appliedPreset?.title ?? L("Custom", "自定义")
    }

    var draftModeLabel: String {
        draftPreset?.title ?? L("Custom", "自定义")
    }

    var powerAllocationCard: some View {
        let sortedPorts = store.facts.ports.sorted { $0.index < $1.index }
        let freeWatts = max(0, budget - allocationTotal)

        return VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Label(L("Temporary Power Allocation", "临时功率分配"), systemImage: "chart.pie.fill")
                            .font(.headline)

                        // Clear hardware-active vs unapplied-preview status badge
                        HStack(spacing: 5) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            Text(L("Active: \(appliedModeLabel)", "当前生效：\(appliedModeLabel)"))
                                .font(.system(size: 10.5, weight: .semibold))
                            if hasPendingAllocationChanges {
                                Text("→")
                                    .foregroundStyle(.tertiary)
                                Text(L("Previewing: \(draftModeLabel)", "预览中：\(draftModeLabel)"))
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(KCStyle.accent)
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(hasPendingAllocationChanges ? KCStyle.accent.opacity(0.12) : Color.green.opacity(0.12))
                                .overlay(
                                    Capsule()
                                        .strokeBorder(hasPendingAllocationChanges ? KCStyle.accent.opacity(0.35) : Color.green.opacity(0.30), lineWidth: 1)
                                )
                        )
                    }
                    Text(L("Cap each port's max wattage within the \(Int(budget)) W total charger budget (active ports ≥ 18 W).", "在 \(Int(budget)) W 总功率上限内为每个接口分配最大功率（开启口 ≥ 18 W）。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(Int(allocationTotal)) / \(Int(budget)) W")
                    .font(.callout.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(overBudget ? KCStyle.hot : .secondary)
            }

            // Interactive preset pills: green check = currently applied on hardware; orange outline = previewing draft
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 8) {
                    ForEach(AllocationPreset.allCases) { preset in
                        let isApplied = appliedPreset == preset
                        let isPreviewing = hasPendingAllocationChanges && draftPreset == preset

                        Button {
                            applyPreset(preset)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: preset.symbol)
                                    .font(.caption.weight(.semibold))
                                Text(preset.title)
                                    .font(.caption.weight(.semibold))
                                if isApplied {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 11))
                                        .foregroundStyle(isPreviewing ? Color.white : Color.green)
                                } else if isPreviewing {
                                    Text(L("Preview", "预览"))
                                        .font(.system(size: 9.5, weight: .bold))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1.5)
                                        .background(Color.white.opacity(0.22), in: Capsule())
                                }
                            }
                            .foregroundStyle(isPreviewing ? Color.white : Color.primary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .fill(
                                        isPreviewing
                                            ? KCStyle.accent
                                            : (isApplied ? Color.green.opacity(colorScheme == .dark ? 0.14 : 0.10) : Color.primary.opacity(colorScheme == .dark ? 0.08 : 0.06))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(
                                                isPreviewing
                                                    ? KCStyle.accent
                                                    : (isApplied ? Color.green.opacity(0.55) : Color.primary.opacity(0.12)),
                                                lineWidth: (isApplied || isPreviewing) ? 1.2 : 1
                                            )
                                    )
                            )
                            .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .onHover { hovering in
                            withAnimation(.spring(response: 0.2, dampingFraction: 0.85)) {
                                hoveredPreset = hovering ? preset : (hoveredPreset == preset ? nil : hoveredPreset)
                            }
                        }
                        .overlay(alignment: .top) {
                            if hoveredPreset == preset {
                                FloatingHoverTip(
                                    symbol: preset.symbol,
                                    title: preset.title,
                                    message: preset.tip,
                                    accent: isApplied ? Color.green : KCStyle.accent
                                )
                                .offset(y: -86)
                                .transition(.opacity.combined(with: .scale(scale: 0.94, anchor: .bottom)))
                                .allowsHitTesting(false)
                            }
                        }
                        .zIndex(hoveredPreset == preset ? 50 : 1)
                    }

                    // Reset to currently applied allocation state
                    Button {
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
                            allocationValues = initialAllocationValues
                            draftPreset = appliedPreset
                        }
                    } label: {
                        Label(L("Reset", "恢复当前"), systemImage: "arrow.counterclockwise")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(hasPendingAllocationChanges ? Color.primary : Color.secondary.opacity(0.45))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(Color.primary.opacity(hasPendingAllocationChanges ? 0.22 : 0.10), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!hasPendingAllocationChanges)

                    Spacer()

                    Button(L("Apply Allocation", "应用分配")) {
                        let watts = sortedPorts.map { Int(allocationValues[$0.index] ?? 0) }
                        store.applyAllocation(watts)
                        withAnimation(.spring(response: 0.28, dampingFraction: 0.84)) {
                            initialAllocationValues = allocationValues
                            appliedPreset = draftPreset
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(KCStyle.accent)
                    .disabled(overBudget || allocationTotal == 0 || !hasPendingAllocationChanges)
                }

                // Subtle status/tip footer line
                if let tipPreset = hoveredPreset {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle")
                            .font(.caption2)
                            .foregroundStyle(KCStyle.accent)
                        Text(tipPreset.tip)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else if hasPendingAllocationChanges {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.circle")
                            .font(.caption2)
                            .foregroundStyle(KCStyle.accent)
                        Text(L("Previewing \(draftModeLabel) — click \"Apply Allocation\" to send to charger, or Reset to revert.", "正在预览「\(draftModeLabel)」——点击「应用分配」下发到小电拼，或点「恢复当前」撤销。"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            // Side-by-side: Live 160W Donut Chart on the left + 5 Port Sliders with distinct colors & USB-A/USB-C icons on the right
            HStack(alignment: .center, spacing: 24) {
                // Pure SwiftUI 160W Donut / Pie Chart (zero Swift Charts SectorMark crash risk)
                PowerBudgetDonut(
                    slices: sortedPorts.enumerated().map { pos, port in
                        PowerBudgetSlice(
                            id: port.index,
                            watts: allocationValues[port.index] ?? 0,
                            color: portColor(at: pos)
                        )
                    },
                    budget: budget,
                    total: allocationTotal,
                    freeWatts: freeWatts,
                    overBudget: overBudget
                )
                .frame(width: 146, height: 146)

                // 5 Port Sliders with physical USB-A / USB-C connector icons and 5 distinct hues
                VStack(spacing: 11) {
                    ForEach(Array(sortedPorts.enumerated()), id: \.element.index) { pos, port in
                        let value = allocationValues[port.index] ?? 0
                        let tint = portColor(at: pos)
                        let isUSBA = port.connectorType == "A"

                        HStack(spacing: 10) {
                            HStack(spacing: 7) {
                                PortConnectorIcon(isUSBA: isUSBA, tint: value > 0 ? tint : .secondary)
                                Text(isUSBA ? "USB-A" : port.name)
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(value > 0 ? .primary : .secondary)
                            }
                            .frame(width: 82, alignment: .leading)

                            Slider(value: Binding(
                                get: { value },
                                set: { newValue in
                                    let snapped = newValue < 9 ? 0 : max(18, newValue.rounded())
                                    allocationValues[port.index] = min(snapped, port.power)
                                    draftPreset = nil
                                }
                            ), in: 0...port.power)
                            .tint(tint)

                            Text(value == 0 ? L("Off", "关") : "\(Int(value)) W")
                                .font(.callout.weight(.semibold))
                                .monospacedDigit()
                                .foregroundStyle(value == 0 ? .tertiary : .primary)
                                .frame(width: 48, alignment: .trailing)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(cardSurface)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(cardBorder, lineWidth: 1))
        )
    }

    func applyPreset(_ preset: AllocationPreset) {
        draftPreset = preset
        switch preset {
        case .laptop: applyLaptopPriority()
        case .even: distributeEvenly()
        case .trio: applyDeskTrio()
        }
    }

    func portColor(at position: Int) -> Color {
        // 5 maximally distinct hues across USB-A, C1, C2, C3, C4
        let palette: [Color] = [
            Color(red: 0.22, green: 0.74, blue: 0.97), // USB-A: Sky Cyan
            KCStyle.accent,                             // C1: Ember Orange
            Color(red: 0.66, green: 0.33, blue: 0.97), // C2: Electric Purple
            Color(red: 0.96, green: 0.62, blue: 0.04), // C3: Amber Gold
            Color(red: 0.13, green: 0.77, blue: 0.37)  // C4: Emerald Green
        ]
        return palette[abs(position) % palette.count]
    }

    func distributeEvenly() {
        let ports = store.facts.ports
        guard !ports.isEmpty else { return }
        let share = (budget / Double(ports.count)).rounded(.down)
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            for port in ports { allocationValues[port.index] = min(max(share, 18), port.power) }
        }
    }

    func applyLaptopPriority() {
        let ports = store.facts.ports.sorted { $0.index < $1.index }
        guard !ports.isEmpty else { return }
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            for port in ports { allocationValues[port.index] = 0 }
            var remaining = budget
            if let c1 = ports.first(where: { $0.name.uppercased() == "C1" }) ?? ports.first {
                let cap = min(100, min(c1.power, remaining))
                allocationValues[c1.index] = cap
                remaining -= cap
            }
            for port in ports where (allocationValues[port.index] ?? 0) == 0 && remaining >= 18 {
                let share = min(30, min(port.power, remaining))
                if share >= 18 {
                    allocationValues[port.index] = share.rounded(.down)
                    remaining -= allocationValues[port.index] ?? 0
                }
            }
        }
    }

    func applyDeskTrio() {
        let ports = store.facts.ports.sorted { $0.index < $1.index }
        guard !ports.isEmpty else { return }
        let targets: [Double] = [65, 45, 32, 18]
        withAnimation(.spring(response: 0.28, dampingFraction: 0.85)) {
            for port in ports { allocationValues[port.index] = 0 }
            let usbCPorts = ports.filter { $0.connectorType != "A" }
            let ordered = usbCPorts + ports.filter { $0.connectorType == "A" }
            var remaining = budget
            for (idx, port) in ordered.prefix(3).enumerated() {
                let desired = idx < targets.count ? targets[idx] : 18
                let cap = min(desired, min(port.power, remaining))
                if cap >= 18 {
                    allocationValues[port.index] = cap.rounded(.down)
                    remaining -= allocationValues[port.index] ?? 0
                }
            }
        }
    }
}
