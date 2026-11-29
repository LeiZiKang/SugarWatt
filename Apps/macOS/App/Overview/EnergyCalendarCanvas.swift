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
                    Text(L("Daily Energy", "每日用电量"))
                        .font(.system(size: 28, weight: .bold))
                    Text(L("Hardware-metered charging energy accumulated per day.", "基于硬件会话电量精确累加的每日用电日历。"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 32) {
                    EditorialHeroMetric(label: L("Today", "今日"), value: KCFormat.energy(wattHours: store.energySummary.todayWattHours), highlight: true)
                    EditorialHeroMetric(label: L("Last 7 Days", "近 7 天"), value: KCFormat.energy(wattHours: store.energySummary.last7DaysWattHours))
                    EditorialHeroMetric(label: L("Peak Day", "单日峰值"), value: KCFormat.energy(wattHours: store.energySummary.peakWattHours))
                    EditorialHeroMetric(label: L("Active Streak", "连续天数"), value: L("\(store.energySummary.currentStreak) days", "\(store.energySummary.currentStreak) 天"))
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
                            ? L("Daily totals stay synced across your Mac and iPhone through your private iCloud Key-Value Store.", "每日电量通过你的私有 iCloud 自动在 Mac 与 iPhone 间合并同步。")
                            : L("Stored locally on this Mac. Enable iCloud Sync in signed builds to share this heatmap with iPhone.", "数据保存在本机。开启 iCloud 签名构建后可与 iPhone 同步热力图。")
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
