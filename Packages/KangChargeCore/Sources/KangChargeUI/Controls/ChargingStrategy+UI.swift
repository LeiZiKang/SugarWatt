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
        case .fast: return L("Dynamic", "动态分配")
        case .slow: return L("Quiet · Cool", "静音低温")
        case .usbA: return L("C4 · USB-A", "C4 模拟 USB-A")
        case .highPerformance: return L("Max \(Int(budget))W", "满载 \(Int(budget))W")
        case .singlePort: return L("C1 140W Solo", "C1 独享")
        }
    }

    var warningHint: String? {
        switch self {
        case .usbA: return L("Ports reconnect briefly", "切换时端口会短时重连")
        case .singlePort: return L("Turns off other ports", "会关闭除 C1 外所有端口")
        default: return nil
        }
    }
}

public extension TemperatureMode {
    var accentColor: Color { self == .power ? KCStyle.accent : .cyan }
}
