import SwiftUI
import KangChargeCore

/// Persists a board's widget order, visibility, and 1×1 / 2×1 spans for one platform.
@MainActor
public final class KCWidgetLayoutStore: ObservableObject {
    public let platform: KCWidgetPlatform
    private let persists: Bool

    @Published public var items: [KCWidgetItem] {
        didSet { save() }
    }

    /// - Parameters:
    ///   - inMemory: skip UserDefaults (previews / tests).
    ///   - preset: explicit items for previews.
    public init(platform: KCWidgetPlatform, inMemory: Bool = false, preset: [KCWidgetItem]? = nil) {
        self.platform = platform
        self.persists = !inMemory && preset == nil
        if let preset {
            self.items = preset
            return
        }
        if !inMemory,
           let data = UserDefaults.standard.data(forKey: KCWidgetRegistry.storageKey(for: platform)),
           let decoded = try? JSONDecoder().decode([KCWidgetItem].self, from: data),
           !decoded.isEmpty {
            let existing = Set(decoded.map(\.module))
            let enabled = KCWidgetRegistry.defaultEnabled(for: platform)
            let missing = KCWidgetRegistry.defaultOrder(for: platform)
                .filter { !existing.contains($0) }
                .map { KCWidgetItem(module: $0, enabled: enabled.contains($0), span: KCWidgetRegistry.descriptor(for: $0).defaultSpan(on: platform)) }
            self.items = decoded + missing
        } else {
            self.items = Self.makeDefault(for: platform)
        }
    }

    public var visibleItems: [KCWidgetItem] {
        let active = items.filter(\.enabled)
        if active.isEmpty {
            return [.hero, .ports].map { KCWidgetItem(module: $0, enabled: true, span: .wide) }
        }
        return active
    }

    public func isEnabled(_ kind: KCWidgetKind) -> Bool {
        items.first { $0.module == kind }?.enabled ?? false
    }

    public func span(of kind: KCWidgetKind) -> KCWidgetSpan {
        items.first { $0.module == kind }?.span ?? KCWidgetRegistry.descriptor(for: kind).defaultSpan(on: platform)
    }

    public func move(from source: IndexSet, to destination: Int) {
        items.move(fromOffsets: source, toOffset: destination)
    }

    /// Direct drag-and-drop reorder on the board.
    public func moveItem(_ dragged: KCWidgetKind, before target: KCWidgetKind) {
        guard dragged != target,
              let fromIndex = items.firstIndex(where: { $0.module == dragged }),
              let toIndex = items.firstIndex(where: { $0.module == target }) else { return }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
            let item = items.remove(at: fromIndex)
            items.insert(item, at: toIndex)
        }
    }

    public func toggle(_ kind: KCWidgetKind) {
        guard let idx = items.firstIndex(where: { $0.module == kind }) else { return }
        if items[idx].enabled && items.filter(\.enabled).count <= 1 { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            items[idx].enabled.toggle()
        }
    }

    public func toggleSpan(_ kind: KCWidgetKind) {
        let spans = KCWidgetRegistry.descriptor(for: kind).spans(on: platform)
        guard spans.count > 1, let idx = items.firstIndex(where: { $0.module == kind }) else { return }
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            items[idx].span = items[idx].span == .compact ? .wide : .compact
        }
    }

    public func reset() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.82)) {
            items = Self.makeDefault(for: platform)
        }
    }

    /// Packs visible items into rows of `columns` (used by the iPhone 2-column board).
    public func packedRows(columns: Int = 2) -> [[KCWidgetItem]] {
        var rows: [[KCWidgetItem]] = []
        var current: [KCWidgetItem] = []
        var used = 0
        for item in visibleItems {
            let span = min(item.span.columns, columns)
            if used + span > columns, !current.isEmpty {
                rows.append(current)
                current = []
                used = 0
            }
            current.append(item)
            used += span
        }
        if !current.isEmpty { rows.append(current) }
        return rows
    }

    public static func makeDefault(for platform: KCWidgetPlatform) -> [KCWidgetItem] {
        let enabled = KCWidgetRegistry.defaultEnabled(for: platform)
        return KCWidgetRegistry.defaultOrder(for: platform).map {
            KCWidgetItem(module: $0, enabled: enabled.contains($0), span: KCWidgetRegistry.descriptor(for: $0).defaultSpan(on: platform))
        }
    }

    private func save() {
        guard persists, let data = try? JSONEncoder().encode(items) else { return }
        UserDefaults.standard.set(data, forKey: KCWidgetRegistry.storageKey(for: platform))
    }
}
