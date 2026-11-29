import SwiftUI
import KangChargeCore

/// Shared presentation for charging modes and thermal policy, so macOS and iOS
/// show the same colors, badges and warnings.
public extension ChargingStrategy {
    var accentColor: Color {
        switch self {
        case .fast: return KCStyle.accent
        case .slow: return .indigo
        case .usbA: return .teal
        case .highPerformance: return .red
        case .singlePort: return .orange
        }
    }

    /// Short spec descriptor shown as a badge (not a name).
    func specBadge(budget: Double) -> String {
        switch self {
        case .fast: return String(localized: "Dynamic", bundle: .module)
        case .slow: return String(localized: "Quiet · Cool", bundle: .module)
        case .usbA: return String(localized: "C4 · USB-A", bundle: .module)
        case .highPerformance: return String(localized: "Max \(Int(budget))W", bundle: .module)
        case .singlePort: return String(localized: "C1 140W Solo", bundle: .module)
        }
    }

    var warningHint: String? {
        switch self {
        case .usbA: return String(localized: "Ports reconnect briefly", bundle: .module)
        case .singlePort: return String(localized: "Turns off other ports", bundle: .module)
        default: return nil
        }
    }
}

public extension TemperatureMode {
    var accentColor: Color { self == .power ? KCStyle.accent : .cyan }
}
