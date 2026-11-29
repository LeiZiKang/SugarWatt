import SwiftUI

/// Small caption + value pair used in editorial dashboards.
public struct EditorialStat: View {
    public let label: String
    public let value: String

    public init(label: String, value: String) {
        self.label = label
        self.value = value
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Text(value)
                .font(.callout.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(.primary)
        }
    }
}

/// Large rounded hero metric with optional charging highlight.
public struct EditorialHeroMetric: View {
    public let label: String
    public let value: String
    public var highlight: Bool

    public init(label: String, value: String, highlight: Bool = false) {
        self.label = label
        self.value = value
        self.highlight = highlight
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 24, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(highlight ? KCStyle.charging : .primary)
        }
    }
}

#Preview("Editorial Metrics") {
    HStack(alignment: .top, spacing: 28) {
        EditorialHeroMetric(label: "Live Output", value: "86.4 W", highlight: true)
        EditorialHeroMetric(label: "Today", value: "142 Wh")
        EditorialStat(label: "Ports Active", value: "3 / 4")
        EditorialStat(label: "Temperature", value: "Cool")
    }
    .padding(24)
}
