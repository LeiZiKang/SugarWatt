import SwiftUI

/// One pure-SwiftUI port power switch for every surface.
/// Renders identically in live windows, Xcode Previews, widgets, and ImageRenderer snapshots.
public struct PortSwitch: View {
    public enum Style: Equatable, Sendable {
        /// Interactive in-app control (macOS rows, menu bar). `scale` resizes the 32×18 base.
        case control(scale: CGFloat = 1.0)
        /// Static 30×18 pill for WidgetKit intent buttons.
        case widget
    }

    private let binding: Binding<Bool>?
    private let staticValue: Bool
    public var style: Style
    @Environment(\.isEnabled) private var isEnabled

    /// Interactive switch bound to state.
    public init(isOn: Binding<Bool>, style: Style = .control()) {
        self.binding = isOn
        self.staticValue = isOn.wrappedValue
        self.style = style
    }

    /// Static display switch (wrap in a `Button(intent:)` for widgets).
    public init(isOn: Bool, style: Style = .widget) {
        self.binding = nil
        self.staticValue = isOn
        self.style = style
    }

    private var isOn: Bool { binding?.wrappedValue ?? staticValue }

    private var metrics: (width: CGFloat, height: CGFloat, inset: CGFloat) {
        switch style {
        case .control(let scale): return (32 * scale, 18 * scale, 2 * scale)
        case .widget: return (30, 18, 2)
        }
    }

    public var body: some View {
        let m = metrics
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(isOn ? KCStyle.charging : Color.primary.opacity(0.15))
            Circle()
                .fill(Color.white)
                .frame(width: m.height - m.inset * 2, height: m.height - m.inset * 2)
                .shadow(color: .black.opacity(0.20), radius: 1.5, y: 0.75)
                .padding(m.inset)
        }
        .frame(width: m.width, height: m.height)
        .opacity(isEnabled ? 1 : 0.45)
        .contentShape(Capsule())
        .modifier(PortSwitchInteraction(binding: binding, isEnabled: isEnabled))
    }
}

private struct PortSwitchInteraction: ViewModifier {
    let binding: Binding<Bool>?
    let isEnabled: Bool

    func body(content: Content) -> some View {
        if let binding {
            content
                .onTapGesture {
                    guard isEnabled else { return }
                    withAnimation(.spring(response: 0.24, dampingFraction: 0.82)) {
                        binding.wrappedValue.toggle()
                    }
                }
                .accessibilityElement()
                .accessibilityValue(binding.wrappedValue ? "On" : "Off")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction { if isEnabled { binding.wrappedValue.toggle() } }
        } else {
            content
        }
    }
}

#Preview("PortSwitch · Styles") {
    struct Demo: View {
        @State private var on = true
        var body: some View {
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    PortSwitch(isOn: $on)
                    PortSwitch(isOn: $on, style: .control(scale: 0.8))
                    PortSwitch(isOn: $on).disabled(true)
                }
                HStack(spacing: 16) {
                    PortSwitch(isOn: true)
                    PortSwitch(isOn: false)
                }
            }
            .padding(24)
        }
    }
    return Demo()
}
