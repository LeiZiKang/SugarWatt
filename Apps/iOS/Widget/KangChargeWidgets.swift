import SwiftUI
import WidgetKit
import KangChargeCore

struct PowerProvider: TimelineProvider {
    func placeholder(in context: Context) -> ChargerEntry { .placeholder }
    func getSnapshot(in context: Context, completion: @escaping (ChargerEntry) -> Void) {
        // WidgetKit's completion handler may be called from any thread.
        nonisolated(unsafe) let completion = completion
        if context.isPreview {
            completion(ChargerEntry(
                date: .now,
                snapshot: SnapshotStore.load() ?? KCDemo.snapshot(),
                energySummary: ChargerSource.currentEnergySummary(weeks: 14),
                state: .live,
                isDemo: ChargerSource.isDemo
            ))
        } else {
            Task { completion(await ChargerEntry.load()) }
        }
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<ChargerEntry>) -> Void) {
        nonisolated(unsafe) let completion = completion
        Task {
            let entry = await ChargerEntry.load()
            let next = Date(timeIntervalSinceNow: entry.state == .stale ? 5 * 60 : 15 * 60)
            // Same reading, re-rendered each minute so the "x min ago" label keeps counting.
            let entries = KCDataAge.minuteSteps(from: entry.date, until: next).map { date in
                var minute = entry
                minute.date = date
                return minute
            }
            completion(Timeline(entries: entries, policy: .after(next)))
        }
    }
}

struct PowerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConfig.widgetKind, provider: PowerProvider()) { entry in
            PowerWidgetView(entry: entry)
        }
        .configurationDisplayName("Charger Power")
        .description("Live power, trend, and interactive port switches.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct EnergyHeatmapWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppConfig.heatmapWidgetKind, provider: PowerProvider()) { entry in
            IOSHeatmapWidgetView(entry: entry)
        }
        .configurationDisplayName("Daily Energy")
        .description("GitHub-style daily charging energy heatmap.")
        .supportedFamilies([.systemMedium, .systemLarge])
    }
}

@main
struct KangChargeWidgets: WidgetBundle {
    var body: some Widget {
        PowerWidget()
        EnergyHeatmapWidget()
        ChargingLiveActivity()
    }
}
