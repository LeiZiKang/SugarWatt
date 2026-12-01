#if os(iOS) || os(macOS)
import SwiftUI
import TipKit

/// Explains that the highlighted charging mode is the last one chosen in SugarWatt:
/// ionbridge-mcp has no tool that reports the charger's current mode.
public struct LastModeTip: Tip {
    public init() {}

    public var title: Text {
        Text(String(localized: "This is the last mode you set", bundle: .module))
    }

    public var message: Text? {
        Text(String(localized: "The charger can't report its current mode, so SugarWatt shows the one you last chose here or on your other devices. If you changed it in the CANDYSIGN app, SugarWatt has no way to know.", bundle: .module))
    }

    public var image: Image? { Image(systemName: "info.bubble") }
}

/// ⓘ button for the Charging Mode title. The tip bubble appears by itself once;
/// after that, tapping the button shows the same explanation again.
public struct LastModeHintButton: View {
    @State private var showsHint = false
    private let tip = LastModeTip()

    public init() {}

    public var body: some View {
        Button {
            tip.invalidate(reason: .actionPerformed)
            showsHint = true
        } label: {
            Image(systemName: "info.circle")
                .foregroundStyle(.secondary)
                .popoverTip(tip, arrowEdge: .top)
        }
        .buttonStyle(.plain)
        .help(String(localized: "This is the last mode you set", bundle: .module))
        .accessibilityLabel(Text(String(localized: "About the charging mode", bundle: .module)))
        .popover(isPresented: $showsHint, arrowEdge: .top) {
            VStack(alignment: .leading, spacing: 6) {
                tip.title.font(.headline)
                tip.message?
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(width: 300, alignment: .leading)
            #if os(iOS)
            .presentationCompactAdaptation(.popover)
            #endif
        }
    }
}

#Preview("Last mode hint") {
    HStack {
        Text("Charging Mode").font(.headline)
        LastModeHintButton()
        Spacer()
    }
    .padding(40)
    .task { try? Tips.configure() }
}
#endif
