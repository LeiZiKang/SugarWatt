import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

struct PortBadge: View {
    let port: PortSnapshot

    var body: some View {
        Text(KCFormat.portBadgeName(port))
            .font(.caption.weight(.semibold))
            .frame(width: 34, height: 34)
            .foregroundStyle(port.isCharging ? Color.white : KCStyle.portTint(for: port))
            .background {
                Circle().fill(port.isCharging ? KCStyle.charging : Color.primary.opacity(0.06))
            }
            .overlay {
                if !port.isCharging {
                    Circle().strokeBorder(Color.primary.opacity(port.enabled ? 0.14 : 0.08), lineWidth: 1)
                }
            }
            .opacity(port.enabled ? 1 : 0.55)
    }
}
