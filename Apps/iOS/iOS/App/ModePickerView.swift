import SwiftUI
import Charts
import KangChargeCore
import KangChargeUI

struct ModePickerView: View {
    @EnvironmentObject var model: AppModel
    @State private var pending: ChargingStrategy?

    var body: some View {
        List(ChargingStrategy.allCases) { strategy in
            Button {
                if strategy.needsConfirmation { pending = strategy }
                else { Task { await model.setStrategy(strategy) } }
            } label: {
                HStack {
                    Image(systemName: strategy.symbol)
                        .foregroundStyle(KCStyle.accent)
                        .frame(width: 28)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(strategy.localizedName)
                            .foregroundStyle(.primary)
                        Text(strategy.localizedSummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    if model.strategy == strategy {
                        Image(systemName: "checkmark")
                            .foregroundStyle(KCStyle.accent)
                    }
                }
                .padding(.vertical, 4)
            }
            .disabled(model.controlling)
        }
        .navigationTitle("Mode")
        .alert(
            "Change charging mode?",
            isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })
        ) {
            Button("Apply") {
                if let pending { Task { await model.setStrategy(pending) } }
                pending = nil
            }
            Button("Cancel", role: .cancel) { pending = nil }
        } message: {
            Text(pending?.localizedSummary ?? "")
        }
    }
}
