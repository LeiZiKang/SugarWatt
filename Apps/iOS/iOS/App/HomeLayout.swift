import SwiftUI
import KangChargeCore
import KangChargeUI

// MARK: - iOS Typealiases backed by shared KangChargeUI KCWidgetRegistry

typealias WidgetSpan = KCWidgetSpan
typealias HomeModule = KCWidgetKind
typealias HomeModuleItem = KCWidgetItem
typealias HomeLayoutStore = KCWidgetLayoutStore

extension KCWidgetKind {
    var defaultSpan: KCWidgetSpan {
        KCWidgetRegistry.descriptor(for: self).defaultSpan(on: .phone)
    }

    var supportsCompact: Bool {
        KCWidgetRegistry.descriptor(for: self).supportsResize(on: .phone)
    }
}

extension KCWidgetItem {
    init(module: KCWidgetKind, enabled: Bool, span: KCWidgetSpan? = nil) {
        self.init(module: module, enabled: enabled, span: span ?? module.defaultSpan)
    }
}

extension KCWidgetLayoutStore {
    @MainActor
    convenience init(previewWidgetGrid: Bool = false) {
        if previewWidgetGrid {
            let preset: [KCWidgetItem] = [
                KCWidgetItem(module: .powerRing, enabled: true, span: .compact),
                KCWidgetItem(module: .todayEnergy, enabled: true, span: .compact),
                KCWidgetItem(module: .ports, enabled: true, span: .wide),
                KCWidgetItem(module: .heatmap, enabled: true, span: .wide),
                KCWidgetItem(module: .equivalents, enabled: true, span: .wide),
                KCWidgetItem(module: .controls, enabled: false, span: .wide),
                KCWidgetItem(module: .hero, enabled: false, span: .wide),
                KCWidgetItem(module: .portDonut, enabled: false, span: .wide),
                KCWidgetItem(module: .rhythm, enabled: false, span: .wide),
            ]
            self.init(platform: .phone, inMemory: true, preset: preset)
        } else {
            self.init(platform: .phone)
        }
    }

    var visibleModules: [KCWidgetKind] {
        visibleItems.map(\.module)
    }
}

/// Widget Gallery & Reorder Sheet backed by shared `KCWidgetStoreView`.
struct CustomizeHomeView: View {
    @ObservedObject var layout: HomeLayoutStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        KCWidgetStoreView(layout: layout, isEditingBoard: .constant(false)) {
            dismiss()
        }
    }
}
