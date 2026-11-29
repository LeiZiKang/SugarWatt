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
                    Text(L("Hardware", "硬件信息"))
                        .font(.system(size: 28, weight: .bold))
                    Text("\(store.facts.localizedBrand) \(store.facts.localizedName)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .top, spacing: 40) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Specifications", "硬件规格"))
                            .font(.headline)
                        InfoLine(L("Product", "产品"), "\(store.facts.localizedBrand) \(store.facts.localizedName)")
                        InfoLine(L("Family", "系列"), store.facts.productFamily)
                        InfoLine(L("Model", "型号"), store.info?.model)
                        InfoLine(L("Serial (PSN)", "序列号"), store.info?.psn)
                        InfoLine(L("Max Output", "最大总功率"), "\(Int(store.facts.maxPowerBudget)) W")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(L("Firmware & Network", "固件与网络"))
                            .font(.headline)
                        InfoLine(L("Firmware", "固件版本"), store.info?.appVersion)
                        InfoLine("FPGA", store.info?.fpgaVersion)
                        InfoLine("Wi-Fi", store.info?.ssid)
                        InfoLine(L("Signal", "信号强度"), store.info?.rssi.map { "\($0) dBm" })
                        InfoLine(L("Channel", "信道"), store.info?.channel.map(String.init))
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
