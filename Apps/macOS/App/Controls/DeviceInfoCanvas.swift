import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - Inline Hardware Info Canvas

struct DeviceInfoCanvas: View {
    @EnvironmentObject private var store: ChargerStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 26) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(String(localized: "Hardware"))
                        .font(.system(size: 28, weight: .bold))
                    Text("\(store.facts.localizedBrand) \(store.facts.localizedName)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .top, spacing: 40) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "Specifications"))
                            .font(.headline)
                        InfoLine(String(localized: "Product"), "\(store.facts.localizedBrand) \(store.facts.localizedName)")
                        InfoLine(String(localized: "Family"), store.facts.productFamily)
                        InfoLine(String(localized: "Model"), store.info?.model)
                        InfoLine(String(localized: "Serial (PSN)"), store.info?.psn)
                        InfoLine(String(localized: "Max Output"), "\(Int(store.facts.maxPowerBudget)) W")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(String(localized: "Firmware & Network"))
                            .font(.headline)
                        InfoLine(String(localized: "Firmware"), store.info?.appVersion)
                        InfoLine("FPGA", store.info?.fpgaVersion)
                        InfoLine("Wi-Fi", store.info?.ssid)
                        InfoLine(String(localized: "Signal"), store.info?.rssi.map { "\($0) dBm" })
                        InfoLine(String(localized: "Channel"), store.info?.channel.map(String.init))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, 32)
            .padding(.top, 24)
            .padding(.bottom, 86)
            .frame(maxWidth: 1280, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}

private struct InfoLine: View {
    let title: String
    let value: String?

    init(_ title: String, _ value: String?) {
        self.title = title
        self.value = value
    }

    var body: some View {
        HStack {
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value?.isEmpty == false ? value! : "—")
                .fontWeight(.medium)
                .textSelection(.enabled)
        }
        .font(.callout)
        .padding(.vertical, 3)
        Divider().opacity(0.35)
    }
}
