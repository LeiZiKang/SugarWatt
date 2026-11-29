import SwiftUI
import KangChargeCore

/// Live miniature OLED preview reflecting brightness level, priority, and idle screen.
public struct LiveOLEDPreview: View {
    public let level: DisplayLevel
    public let priority: StatusDisplayMode
    public let idle: IdleDisplay
    public let idleColor: Color
    public let watts: Double
    public var showsCaption: Bool

    public init(
        level: DisplayLevel,
        priority: StatusDisplayMode,
        idle: IdleDisplay,
        idleColor: Color,
        watts: Double,
        showsCaption: Bool = true
    ) {
        self.level = level
        self.priority = priority
        self.idle = idle
        self.idleColor = idleColor
        self.watts = watts
        self.showsCaption = showsCaption
    }

    private var screenOpacity: Double {
        switch level {
        case .off: return 0.0
        case .low: return 0.36
        case .medium: return 0.72
        case .high: return 1.0
        }
    }

    private var glowRadius: CGFloat {
        switch level {
        case .off: return 0
        case .low: return 2
        case .medium: return 6
        case .high: return 11
        }
    }

    public var body: some View {
        VStack(spacing: 5) {
            ZStack {
                // Dark glass hardware bezel
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.black)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.16), lineWidth: 1.5)
                    )

                if level == .off {
                    Text("OFF")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.18))
                } else if priority == .power {
                    VStack(spacing: 2) {
                        Text(String(format: "%.1f", watts))
                            .font(.system(size: 20, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(Color.white)
                        Text("WATTS")
                            .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(KCStyle.accent)
                    }
                    .opacity(screenOpacity)
                    .shadow(color: KCStyle.accent.opacity(0.6), radius: glowRadius)
                } else {
                    VStack(spacing: 4) {
                        Image(systemName: idle.symbol)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(idleColor)
                        Text(idle.localizedName)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                    .opacity(screenOpacity)
                    .shadow(color: idleColor.opacity(0.75), radius: glowRadius)
                }
            }
            .frame(width: 112, height: 64)
            .animation(.easeInOut(duration: 0.22), value: level)
            .animation(.easeInOut(duration: 0.22), value: priority)
            .animation(.easeInOut(duration: 0.22), value: idle)

            if showsCaption {
                Text(String(localized: "OLED Preview", bundle: .module))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.tertiary)
            }
        }
    }
}

#Preview("LiveOLEDPreview · All Levels") {
    HStack(spacing: 14) {
        ForEach(DisplayLevel.allCases) { level in
            LiveOLEDPreview(level: level, priority: .power, idle: IdleDisplay.allCases[0], idleColor: KCStyle.charging, watts: 86.4)
        }
    }
    .padding(24)
    .preferredColorScheme(.dark)
}

#Preview("LiveOLEDPreview · Idle Screens") {
    HStack(spacing: 14) {
        ForEach(IdleDisplay.allCases) { idle in
            LiveOLEDPreview(level: .high, priority: StatusDisplayMode.allCases.first { $0 != .power } ?? .power, idle: idle, idleColor: KCStyle.charging, watts: 0)
        }
    }
    .padding(24)
}
