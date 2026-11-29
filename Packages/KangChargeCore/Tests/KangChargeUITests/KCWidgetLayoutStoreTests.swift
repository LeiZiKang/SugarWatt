import XCTest
@testable import KangChargeUI

final class KCWidgetRegistryTests: XCTestCase {
    func testEveryKindHasExactlyOneDescriptor() {
        let kinds = KCWidgetRegistry.all.map(\.kind)
        XCTAssertEqual(Set(kinds), Set(KCWidgetKind.allCases))
        XCTAssertEqual(kinds.count, KCWidgetKind.allCases.count)
    }

    func testDefaultOrderCoversEveryKindOnEachPlatform() {
        for platform in [KCWidgetPlatform.mac, .phone] {
            let order = KCWidgetRegistry.defaultOrder(for: platform)
            XCTAssertEqual(order.count, KCWidgetKind.allCases.count, "\(platform)")
            XCTAssertEqual(Set(order), Set(KCWidgetKind.allCases), "\(platform)")
            XCTAssertTrue(KCWidgetRegistry.defaultEnabled(for: platform).isSubset(of: Set(order)))
        }
    }

    func testDefaultOrderAndEnabledSets() {
        XCTAssertEqual(KCWidgetRegistry.defaultOrder(for: .phone).first, .hero)
        XCTAssertEqual(KCWidgetRegistry.defaultOrder(for: .mac).first, .powerRing)
        XCTAssertEqual(KCWidgetRegistry.defaultEnabled(for: .phone), [.hero, .ports, .heatmap, .controls])
        XCTAssertEqual(KCWidgetRegistry.defaultEnabled(for: .mac), [.powerRing, .ports, .portDonut, .heatmap])
    }

    func testEveryDescriptorHasSpansOnBothPlatforms() {
        for descriptor in KCWidgetRegistry.all {
            XCTAssertFalse(descriptor.macSpans.isEmpty, descriptor.id)
            XCTAssertFalse(descriptor.phoneSpans.isEmpty, descriptor.id)
        }
    }

    /// Persisted keys and raw values must never change: existing user layouts depend on them.
    func testPersistedIdentifiersAreStable() {
        XCTAssertEqual(KCWidgetRegistry.storageKey(for: .phone), "sugarwatt.ios.homeLayout.v2")
        XCTAssertEqual(KCWidgetRegistry.storageKey(for: .mac), "sugarwatt.mac.bentoLayout.v1")
        XCTAssertEqual(KCWidgetKind.allCases.map(\.rawValue),
                       ["hero", "powerRing", "todayEnergy", "ports", "heatmap", "equivalents", "portDonut", "rhythm", "controls"])
    }
}

@MainActor
final class KCWidgetLayoutStoreTests: XCTestCase {
    private var savedValues: [String: Any] = [:]
    private let keys = [KCWidgetPlatform.mac, .phone].map(KCWidgetRegistry.storageKey(for:))

    override func setUp() async throws {
        // Keep whatever the test host already stored, and start each test from a clean slate.
        for key in keys {
            savedValues[key] = UserDefaults.standard.object(forKey: key)
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    override func tearDown() async throws {
        for key in keys {
            if let value = savedValues[key] {
                UserDefaults.standard.set(value, forKey: key)
            } else {
                UserDefaults.standard.removeObject(forKey: key)
            }
        }
    }

    func testFreshStoreUsesRegistryDefaults() {
        for platform in [KCWidgetPlatform.mac, .phone] {
            let store = KCWidgetLayoutStore(platform: platform, inMemory: true)
            XCTAssertEqual(store.items.map(\.module), KCWidgetRegistry.defaultOrder(for: platform))
            XCTAssertEqual(Set(store.items.filter(\.enabled).map(\.module)), KCWidgetRegistry.defaultEnabled(for: platform))
            for item in store.items {
                XCTAssertEqual(item.span, KCWidgetRegistry.descriptor(for: item.module).defaultSpan(on: platform))
            }
        }
    }

    func testToggleKeepsAtLeastOneWidgetEnabled() {
        let store = KCWidgetLayoutStore(platform: .phone, inMemory: true)
        for kind in store.items.filter(\.enabled).map(\.module) {
            store.toggle(kind)
        }
        let enabled = store.items.filter(\.enabled)
        XCTAssertEqual(enabled.count, 1, "the last enabled widget must not be switched off")
        XCTAssertEqual(store.visibleItems.map(\.module), enabled.map(\.module))

        store.toggle(.rhythm)
        XCTAssertTrue(store.isEnabled(.rhythm))
        XCTAssertEqual(store.items.filter(\.enabled).count, 2)
    }

    func testToggleSpanOnlyAffectsResizableWidgets() {
        let store = KCWidgetLayoutStore(platform: .phone, inMemory: true)

        XCTAssertEqual(store.span(of: .powerRing), .compact)
        store.toggleSpan(.powerRing)
        XCTAssertEqual(store.span(of: .powerRing), .wide)
        store.toggleSpan(.powerRing)
        XCTAssertEqual(store.span(of: .powerRing), .compact)

        // Ports only supports 2×1.
        store.toggleSpan(.ports)
        XCTAssertEqual(store.span(of: .ports), .wide)
    }

    func testMoveItemBeforeTarget() {
        let store = KCWidgetLayoutStore(platform: .phone, inMemory: true)
        store.moveItem(.rhythm, before: .hero)
        XCTAssertEqual(store.items.first?.module, .rhythm)
        XCTAssertEqual(store.items.count, KCWidgetKind.allCases.count)
    }

    func testPersistenceRoundTrip() {
        let store = KCWidgetLayoutStore(platform: .phone)
        store.moveItem(.rhythm, before: .hero)
        store.toggle(.rhythm)
        store.toggleSpan(.powerRing)

        let reloaded = KCWidgetLayoutStore(platform: .phone)
        XCTAssertEqual(reloaded.items, store.items)
        XCTAssertTrue(reloaded.isEnabled(.rhythm))
        XCTAssertEqual(reloaded.span(of: .powerRing), .wide)

        // The other platform keeps its own layout.
        let mac = KCWidgetLayoutStore(platform: .mac)
        XCTAssertEqual(mac.items, KCWidgetLayoutStore.makeDefault(for: .mac))
    }

    func testInMemoryStoreDoesNotPersist() {
        let store = KCWidgetLayoutStore(platform: .phone, inMemory: true)
        store.toggle(.rhythm)
        XCTAssertNil(UserDefaults.standard.data(forKey: KCWidgetRegistry.storageKey(for: .phone)))
    }

    func testReloadAppendsWidgetsMissingFromSavedLayout() throws {
        let saved = [KCWidgetItem(module: .ports, enabled: true, span: .wide)]
        UserDefaults.standard.set(try JSONEncoder().encode(saved), forKey: KCWidgetRegistry.storageKey(for: .phone))

        let store = KCWidgetLayoutStore(platform: .phone)
        XCTAssertEqual(store.items.first, saved.first)
        XCTAssertEqual(Set(store.items.map(\.module)), Set(KCWidgetKind.allCases))
    }

    func testResetRestoresDefaults() {
        let store = KCWidgetLayoutStore(platform: .mac, inMemory: true)
        store.moveItem(.rhythm, before: .powerRing)
        store.toggle(.rhythm)
        store.reset()
        XCTAssertEqual(store.items, KCWidgetLayoutStore.makeDefault(for: .mac))
    }

    func testPackedRowsFillTwoColumns() {
        let preset = [
            KCWidgetItem(module: .powerRing, enabled: true, span: .compact),
            KCWidgetItem(module: .todayEnergy, enabled: true, span: .compact),
            KCWidgetItem(module: .hero, enabled: true, span: .wide),
            KCWidgetItem(module: .equivalents, enabled: true, span: .compact),
            KCWidgetItem(module: .ports, enabled: true, span: .wide),
            KCWidgetItem(module: .rhythm, enabled: false, span: .wide),
        ]
        let store = KCWidgetLayoutStore(platform: .phone, preset: preset)
        XCTAssertEqual(store.packedRows().map { $0.map(\.module) },
                       [[.powerRing, .todayEnergy], [.hero], [.equivalents], [.ports]])
    }
}
