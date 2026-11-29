import SwiftUI
import KangChargeCore

/// Picks between two runtime values that carry their own English / Chinese text (registry
/// descriptors, remote JSON). Fixed UI text belongs in the String Catalog instead.
func localizedPick(_ en: String, _ zh: String) -> String {
    Locale.kcPrefersChinese ? zh : en
}

extension View {
    /// Cross-platform hover hook: forwards to `onHover` where available, no-op on watchOS.
    @ViewBuilder
    func kcOnHover(_ action: @escaping (Bool) -> Void) -> some View {
        #if os(watchOS)
        self
        #else
        self.onHover(perform: action)
        #endif
    }

    /// Cross-platform text selection: enabled where available, no-op on watchOS.
    @ViewBuilder
    func kcTextSelectable() -> some View {
        #if os(watchOS)
        self
        #else
        self.textSelection(.enabled)
        #endif
    }
}
