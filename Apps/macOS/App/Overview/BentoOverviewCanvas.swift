import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - Adaptive Bento Overview (v2.2 · Read layer)

/// Matte bottom canvas: free-composition Bento widgets from `KCWidgetRegistry`
/// (3 → 2 → 1 columns as the window narrows). The top-right corner stays empty by design.
struct BentoOverviewCanvas: View {
    @EnvironmentObject private var store: ChargerStore
    @EnvironmentObject private var updater: UpdateChecker
    @ObservedObject var layout: KCWidgetLayoutStore
    @Binding var isEditing: Bool
    var onSelectPort: (PortSnapshot) -> Void
    var onOpenEnergy: () -> Void = {}

    private var boardData: KCWidgetBoardData {
        KCWidgetBoardData(
            snapshot: store.snapshot ?? KCDemo.snapshot(),
            energySummary: store.energySummary,
            energyAnalytics: store.energyAnalytics,
            isOnline: store.connection == .online,
            batteryByPort: store.pd.compactMapValues(\.batteryFraction),
            strategy: store.lastStrategy,
            thermal: store.temperatureMode,
            busyPorts: Set(store.ports.map(\.index).filter { store.busy.contains("port-\($0)") })
        )
    }

    private var subtitle: String {
        var parts = [store.facts.localizedName]
        if let version = store.info?.appVersion { parts.append("Firmware \(version)") }
        if let updated = store.lastUpdated {
            parts.append(L("Updated \(updated.formatted(date: .omitted, time: .shortened))", "更新于 \(updated.formatted(date: .omitted, time: .shortened))"))
        }
        return parts.joined(separator: " · ")
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if case .available(let version, let url, _) = updater.status {
                    UpdateBanner(version: version, url: url)
                }

                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("Overview", "总览"))
                            .font(.system(size: 26, weight: .bold))
                        Text(isEditing ? L("Drag to reorder · − to remove · 1×1 / 2×1 to resize", "拖动排序 · − 移除 · 1×1 / 2×1 调整尺寸") : subtitle)
                            .font(.caption)
                            .foregroundStyle(isEditing ? AnyShapeStyle(KCStyle.accent) : AnyShapeStyle(.secondary))
                            .contentTransition(.opacity)
                    }
                    Spacer(minLength: 12)
                    if isEditing { doneButton }
                }

                KCBentoBoard(
                    layout: layout,
                    data: boardData,
                    actions: KCWidgetBoardActions(
                        onSelectPort: onSelectPort,
                        onSetPortPower: { port, on in store.setPort(port.index, on: on) },
                        onSetThermal: { store.setTemperature($0) },
                        onOpenAnalytics: onOpenEnergy
                    ),
                    isEditing: $isEditing
                )
            }
            .padding(.horizontal, 28)
            .padding(.top, 22)
            .padding(.bottom, 96)
            .frame(maxWidth: 1360, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
            // Clicking empty canvas also leaves edit mode (cards sit on top and keep their clicks).
            .background(
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture { if isEditing { finishEditing() } }
            )
        }
        .animation(.easeOut(duration: 0.18), value: isEditing)
    }

    /// ✓ Done: the way out of edit mode (Esc works too).
    private var doneButton: some View {
        Button(action: finishEditing) {
            Label(L("Done", "完成"), systemImage: "checkmark")
                .font(.callout.weight(.semibold))
                .padding(.horizontal, 4)
        }
        .buttonStyle(.borderedProminent)
        .tint(KCStyle.accent)
        .controlSize(.large)
        .keyboardShortcut(.cancelAction)
        .help(L("Finish editing (Esc)", "完成编辑（Esc）"))
        .transition(.scale(scale: 0.9).combined(with: .opacity))
    }

    private func finishEditing() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.86)) { isEditing = false }
    }
}
