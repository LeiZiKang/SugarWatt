import SwiftUI
import KangChargeCore
import KangChargeUI

/// Full-screen live power chart, opened by tapping the car-gauge card on Overview.
/// Mirrors the Mac Live Power card: labeled time / watt axes, plus drag-to-scrub
/// that shows the exact time and wattage under the finger. Rotating to landscape
/// gives the chart the full width.
struct PowerDetailView: View {
    @EnvironmentObject private var model: AppModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var range: Range = .thirtyMinutes

    enum Range: Int, CaseIterable, Identifiable {
        case fiveMinutes = 5, thirtyMinutes = 30, twoHours = 120
        var id: Int { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .fiveMinutes: return "5 min"
            case .thirtyMinutes: return "30 min"
            case .twoHours: return "2 h"
            }
        }
    }

    private var snapshot: ChargerSnapshot { model.snapshot ?? KCDemo.snapshot() }
    private var budget: Double { SnapshotStore.loadFacts()?.maxPowerBudget ?? 160 }
    private var isLandscape: Bool { verticalSizeClass == .compact }

    private var points: [PowerPoint] {
        let cutoff = Date().addingTimeInterval(-Double(range.rawValue) * 60)
        let recent = snapshot.history.filter { $0.date >= cutoff }
        return recent.count >= 2 ? recent : snapshot.history
    }

    var body: some View {
        NavigationStack {
            Group {
                if isLandscape {
                    HStack(alignment: .top, spacing: 16) {
                        chartCard(height: 210)
                        VStack(spacing: 12) {
                            header
                            statsGrid(columns: 2)
                        }
                        .frame(width: 270)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                } else {
                    ScrollView {
                        VStack(spacing: 14) {
                            header
                            chartCard(height: 300)
                            statsGrid(columns: 2)
                        }
                        .padding(16)
                    }
                }
            }
            .background(KCStyle.canvasBackground(for: colorScheme).ignoresSafeArea())
            .navigationTitle("Live Power")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 14) {
            KCStoredPowerGauge(watts: snapshot.totalPower, maxWatts: budget, showsScale: true, showsReadout: false)
                .frame(width: 84, height: 84)
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(KCFormat.watts(snapshot.totalPower))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                    Text("W")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                Text("\(snapshot.chargingCount) charging · \(KCFormat.watts(max(0, budget - snapshot.totalPower))) W free")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(cardBackground)
        .animation(.snappy, value: snapshot.totalPower)
    }

    // MARK: Chart

    private func chartCard(height: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Range", selection: $range) {
                ForEach(Range.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)

            LiveLoadChart(points: points, showAxes: true, height: height, scrubbable: true)

            Text("Drag along the curve to read the exact time and wattage.")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(14)
        .background(cardBackground)
    }

    // MARK: Stats

    private func statsGrid(columns: Int) -> some View {
        let watts = points.map(\.watts)
        let peak = watts.max() ?? 0
        let low = watts.min() ?? 0
        let average = watts.isEmpty ? 0 : watts.reduce(0, +) / Double(watts.count)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
            stat("Peak", "\(KCFormat.watts(peak)) W", symbol: "arrow.up")
            stat("Average", "\(KCFormat.watts(average)) W", symbol: "equal")
            stat("Low", "\(KCFormat.watts(low)) W", symbol: "arrow.down")
            stat("Energy", KCFormat.energy(wattHours: Self.energy(points)), symbol: "bolt.fill")
        }
    }

    private func stat(_ title: LocalizedStringKey, _ value: String, symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: symbol)
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title3, design: .rounded, weight: .semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(cardBackground)
        .accessibilityElement(children: .combine)
    }

    /// Trapezoidal integral of the samples, in watt-hours.
    static func energy(_ points: [PowerPoint]) -> Double {
        zip(points, points.dropFirst()).reduce(0) { total, pair in
            let hours = pair.1.date.timeIntervalSince(pair.0.date) / 3600
            return total + (pair.0.watts + pair.1.watts) / 2 * max(0, hours)
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 20, style: .continuous)
            .fill(KCStyle.cardBackground(for: colorScheme))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 0.75))
    }
}

#Preview("Power Detail · Portrait") {
    PowerDetailView()
        .environmentObject(AppModel(previewDemo: true))
}

#Preview("Power Detail · Landscape", traits: .landscapeLeft) {
    PowerDetailView()
        .environmentObject(AppModel(previewDemo: true))
}

#Preview("Power Detail · Dark") {
    PowerDetailView()
        .environmentObject(AppModel(previewDemo: true))
        .preferredColorScheme(.dark)
}
