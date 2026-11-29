import SwiftUI
import KangChargeCore

/// Package-internal bilingual helper (English-first, automatic Simplified Chinese).
/// Kept `internal` so it never clashes with the apps' own global `L(_:_:)`.
func L(_ en: String, _ zh: String) -> String {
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
