import SwiftUI
import WidgetKit
import KangChargeCore
import KangChargeUI
import KangChargeWidgetUI

// MARK: - macOS Widget Gallery Preview (Shared KangChargeWidgetUI)

private struct LargeWidgetShowcase: View {
    @State private var dark = true

    private var demoEntry: KCWidgetEntry {
        KCWidgetEntry(
            date: .now,
            snapshot: KCDemo.snapshot(),
            energySummary: KCDemo.energySummary(weeks: 26),
            isStale: false,
            batteryByPort: PortBatteryCache.demoSample
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("macOS Desktop Widgets · Shared KangChargeWidgetUI")
                        .font(.title3.weight(.semibold))
                    Text("Device icon + USB-PD battery ring + session Wh + industrial LED pressure matrix.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(dark ? "Light Mode" : "Dark Mode") { dark.toggle() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }

            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Large Power Widget")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(KCStyle.accent)
                    KCLargePowerWidget(entry: demoEntry)
                        .padding(16)
                        .frame(width: 364, height: 360)
                        .background(KCWidgetSurface())
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(dark ? 0.32 : 0.12), radius: 12, y: 4)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text("Large Heatmap Widget")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    KCEnergyHeatmapWidget(entry: demoEntry, size: .large, variant: .mac)
                        .padding(16)
                        .frame(width: 364, height: 360)
                        .background(KCWidgetSurface())
                        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .shadow(color: .black.opacity(dark ? 0.32 : 0.12), radius: 12, y: 4)
                }
            }
        }
        .padding(24)
        .background(Color(nsColor: .windowBackgroundColor))
        .preferredColorScheme(dark ? .dark : .light)
    }
}

#Preview("Large Widgets · Light & Dark") {
    LargeWidgetShowcase()
}
