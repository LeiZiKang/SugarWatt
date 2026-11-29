import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

// MARK: - Dedicated Energy Calendar Canvas

struct EnergyCalendarCanvas: View {
    @EnvironmentObject private var store: ChargerStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "Daily Energy"))
                        .font(.system(size: 28, weight: .bold))
                    Text(String(localized: "Hardware-metered charging energy accumulated per day."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 32) {
                    EditorialHeroMetric(label: String(localized: "Today"), value: KCFormat.energy(wattHours: store.energySummary.todayWattHours), highlight: true)
                    EditorialHeroMetric(label: String(localized: "Last 7 Days"), value: KCFormat.energy(wattHours: store.energySummary.last7DaysWattHours))
                    EditorialHeroMetric(label: String(localized: "Peak Day"), value: KCFormat.energy(wattHours: store.energySummary.peakWattHours))
                    EditorialHeroMetric(label: String(localized: "Active Streak"), value: String(localized: "\(store.energySummary.currentStreak) days"))
                    Spacer()
                }

                Divider().opacity(0.6)

                EnergyHeatmapView(
                    summary: store.energySummary,
                    tint: KCStyle.charging,
                    cellSpacing: 4,
                    cornerRadius: 3.5,
                    maxCellSize: 13,
                    interactive: true,
                    showLegend: true,
                    showHeader: true,
                    showAxisLabels: true
                )

                Divider().opacity(0.6)

                EnergyEquivalentsCard(totalWattHours: store.energySummary.totalWattHours)

                Divider().opacity(0.6)

                HStack(alignment: .top, spacing: 28) {
                    PortEnergyDonutChart(shares: store.energyAnalytics.portShares)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    EnergyTimePatternChart(analytics: store.energyAnalytics)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                Divider().opacity(0.6)

                HStack(spacing: 10) {
                    Image(systemName: EnergyLedger.shared.isCloudAvailable && AppConfig.iCloudEnergySyncEnabled ? "icloud" : "internaldrive")
                        .foregroundStyle(.secondary)
                    Text(
                        EnergyLedger.shared.isCloudAvailable && AppConfig.iCloudEnergySyncEnabled
                            ? String(localized: "Daily totals stay synced across your Mac and iPhone through your private iCloud Key-Value Store.")
                            : String(localized: "Stored locally on this Mac. Enable iCloud Sync in signed builds to share this heatmap with iPhone.")
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 92)
            .frame(maxWidth: 1280, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}
