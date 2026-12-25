import XCTest
@testable import KangChargeCore

final class EnergyLedgerTests: XCTestCase {
    private func makeDefaults() -> UserDefaults {
        let suite = "KangChargeCoreTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    func testSameSessionAccumulatesDeltaOnly() {
        let defaults = makeDefaults()
        let ledger = EnergyLedger(defaults: defaults, enableCloudSync: false)
        let now = Date(timeIntervalSince1970: 1_764_150_000)

        let added1 = ledger.record(details: [PortDetail(port: 2, sessionChargeMwh: 10_000, sessionId: 42)], at: now)
        XCTAssertEqual(added1, 10_000, accuracy: 0.01)

        let added2 = ledger.record(details: [PortDetail(port: 2, sessionChargeMwh: 16_500, sessionId: 42)], at: now.addingTimeInterval(60))
        XCTAssertEqual(added2, 6_500, accuracy: 0.01)

        let dayKey = EnergyLedger.dayKey(for: now)
        XCTAssertEqual(ledger.dailyMap()[dayKey] ?? 0, 16_500, accuracy: 0.01)
    }

    func testNewSessionAddsFullSessionEnergy() {
        let defaults = makeDefaults()
        let ledger = EnergyLedger(defaults: defaults, enableCloudSync: false)
        let now = Date(timeIntervalSince1970: 1_764_150_000)

        _ = ledger.record(details: [PortDetail(port: 2, sessionChargeMwh: 20_000, sessionId: 1)], at: now)
        _ = ledger.record(details: [PortDetail(port: 2, sessionChargeMwh: 8_000, sessionId: 2)], at: now.addingTimeInterval(300))

        let dayKey = EnergyLedger.dayKey(for: now)
        XCTAssertEqual(ledger.dailyMap()[dayKey] ?? 0, 28_000, accuracy: 0.01)
    }

    func testCloudMergeUsesMonotonicMaxWithoutDoubleCounting() {
        let defaults = makeDefaults()
        let ledger = EnergyLedger(defaults: defaults, enableCloudSync: false)
        let now = Date(timeIntervalSince1970: 1_764_150_000)
        let dayKey = EnergyLedger.dayKey(for: now)

        _ = ledger.record(details: [PortDetail(port: 2, sessionChargeMwh: 30_000, sessionId: 1)], at: now)

        // Smaller remote value must not reduce local total.
        XCTAssertFalse(ledger.merge(remoteDailyMwh: [dayKey: 25_000], referenceDate: now))
        XCTAssertEqual(ledger.dailyMap()[dayKey] ?? 0, 30_000, accuracy: 0.01)

        // Larger remote value (e.g. Mac 8s polling) upgrades local total without summing.
        XCTAssertTrue(ledger.merge(remoteDailyMwh: [dayKey: 55_000], referenceDate: now))
        XCTAssertEqual(ledger.dailyMap()[dayKey] ?? 0, 55_000, accuracy: 0.01)
    }

    func testSummaryComputesStreakAndLevels() {
        let calendar = Calendar(identifier: .gregorian)
        let end = Date(timeIntervalSince1970: 1_764_150_000)
        let d0 = EnergyLedger.dayKey(for: end, calendar: calendar)
        let d1 = EnergyLedger.dayKey(for: calendar.date(byAdding: .day, value: -1, to: end)!, calendar: calendar)
        let d2 = EnergyLedger.dayKey(for: calendar.date(byAdding: .day, value: -2, to: end)!, calendar: calendar)

        let summary = EnergyLedger.buildSummary(from: [d0: 120_000, d1: 240_000, d2: 60_000], weeks: 4, endingAt: end, calendar: calendar)
        XCTAssertEqual(summary.days.count, 28)
        XCTAssertEqual(summary.todayWattHours, 120, accuracy: 0.01)
        XCTAssertEqual(summary.currentStreak, 3)
        XCTAssertEqual(summary.activeDays, 3)
    }

    func testExtractMCPURLFromCandySignParagraph() {
        let sample = """
        现在安装控制「AI 小电拼 Mirror」的技能：阅读 `https://mcp.thecandysign.com/0000000000000000/SKILL.md`。这台小电拼的名字是「Desk Charger」。MCP 服务器的地址是 `https://mcp.thecandysign.com/0000000000000000/deadbeef/sse`。
        """
        let extracted = AppConfig.extractMCPInput(from: sample)
        XCTAssertEqual(extracted?.url.absoluteString, "https://mcp.thecandysign.com/0000000000000000/deadbeef/sse")
        XCTAssertEqual(extracted?.suggestedNickname, "Desk Charger")
        XCTAssertEqual(extracted?.extractedFromText, true)
    }

    func testExtractMCPURLIgnoresSkillDocOnly() {
        let onlyDoc = "阅读 `https://mcp.thecandysign.com/0000000000000000/SKILL.md`。"
        XCTAssertNil(AppConfig.extractMCPInput(from: onlyDoc))
        XCTAssertNil(AppConfig.validatedServerURL(onlyDoc))
    }

    func testExtractMCPURLHandlesBareAddress() {
        let bare = "  https://mcp.thecandysign.com/0000000000000000/deadbeef/sse  "
        let extracted = AppConfig.extractMCPInput(from: bare)
        XCTAssertEqual(extracted?.url.absoluteString, "https://mcp.thecandysign.com/0000000000000000/deadbeef/sse")
        XCTAssertEqual(extracted?.extractedFromText, false)
    }

    func testAdoptStrategyIfNewerRespectsTimestamps() {
        let defaults = makeDefaults()
        nonisolated(unsafe) var notified: [ChargingStrategy] = []
        let token = NotificationCenter.default.addObserver(
            forName: AppConfig.strategyDidSyncNotification,
            object: nil,
            queue: nil
        ) { note in
            if let mode = note.object as? ChargingStrategy { notified.append(mode) }
        }
        defer { NotificationCenter.default.removeObserver(token) }

        XCTAssertFalse(AppConfig.adoptStrategyIfNewer(.slow, at: 0, in: defaults))
        XCTAssertTrue(AppConfig.adoptStrategyIfNewer(.slow, at: 100, in: defaults))
        XCTAssertEqual(defaults.object(forKey: AppConfig.Key.lastStrategy) as? Int, ChargingStrategy.slow.rawValue)
        XCTAssertEqual(defaults.double(forKey: AppConfig.Key.lastStrategyAt), 100)

        // Older or equal timestamps must not overwrite the newer mode.
        XCTAssertFalse(AppConfig.adoptStrategyIfNewer(.fast, at: 90, in: defaults))
        XCTAssertFalse(AppConfig.adoptStrategyIfNewer(.fast, at: 100, in: defaults))
        XCTAssertEqual(defaults.object(forKey: AppConfig.Key.lastStrategy) as? Int, ChargingStrategy.slow.rawValue)

        // Same strategy with a newer timestamp advances timestamp without firing a change notification.
        XCTAssertFalse(AppConfig.adoptStrategyIfNewer(.slow, at: 150, in: defaults))
        XCTAssertEqual(defaults.double(forKey: AppConfig.Key.lastStrategyAt), 150)

        // Newer different strategy adopts and posts a notification.
        XCTAssertTrue(AppConfig.adoptStrategyIfNewer(.usbA, at: 200, in: defaults))
        XCTAssertEqual(defaults.object(forKey: AppConfig.Key.lastStrategy) as? Int, ChargingStrategy.usbA.rawValue)
        XCTAssertEqual(notified, [.slow, .usbA])
    }

    private final class FakeStrategyCloudStore: StrategyCloudStore {
        private var storage: [String: [String: Any]] = [:]
        var synchronizeCount = 0

        func dictionary(forKey: String) -> [String: Any]? {
            storage[forKey]
        }

        func set(_ aDictionary: [String: Any]?, forKey: String) {
            if let aDictionary {
                storage[forKey] = aDictionary
            } else {
                storage.removeValue(forKey: forKey)
            }
        }

        @discardableResult
        func synchronize() -> Bool {
            synchronizeCount += 1
            return true
        }
    }

    func testSyncStrategyWithCloudPullsNewerAndPushesLocalAndBackfillsLegacy() {
        let defaults = makeDefaults()
        let cloud = FakeStrategyCloudStore()

        // 1. Legacy local strategy with timestamp 0 backfills to cloud at 1.0.
        defaults.set(ChargingStrategy.slow.rawValue, forKey: AppConfig.Key.lastStrategy)
        XCTAssertFalse(AppConfig.syncStrategyWithCloud(pullFirst: true, in: defaults, cloud: cloud))
        XCTAssertEqual(cloud.synchronizeCount, 2)
        XCTAssertEqual(defaults.double(forKey: AppConfig.Key.lastStrategyAt), 1.0)
        XCTAssertEqual((cloud.dictionary(forKey: "sugarwatt.lastStrategy.v1")?["mode"] as? NSNumber)?.intValue, ChargingStrategy.slow.rawValue)

        // 2. Remote newer strategy pulls into local and posts notification.
        cloud.set(["mode": ChargingStrategy.usbA.rawValue, "at": 500.0], forKey: "sugarwatt.lastStrategy.v1")
        XCTAssertTrue(AppConfig.syncStrategyWithCloud(pullFirst: true, in: defaults, cloud: cloud))
        XCTAssertEqual(defaults.object(forKey: AppConfig.Key.lastStrategy) as? Int, ChargingStrategy.usbA.rawValue)
        XCTAssertEqual(defaults.double(forKey: AppConfig.Key.lastStrategyAt), 500.0)

        // 3. Newer local strategy pushes up to stale cloud.
        defaults.set(ChargingStrategy.highPerformance.rawValue, forKey: AppConfig.Key.lastStrategy)
        defaults.set(900.0, forKey: AppConfig.Key.lastStrategyAt)
        XCTAssertFalse(AppConfig.syncStrategyWithCloud(pullFirst: true, in: defaults, cloud: cloud))
        XCTAssertEqual((cloud.dictionary(forKey: "sugarwatt.lastStrategy.v1")?["mode"] as? NSNumber)?.intValue, ChargingStrategy.highPerformance.rawValue)
        XCTAssertEqual((cloud.dictionary(forKey: "sugarwatt.lastStrategy.v1")?["at"] as? NSNumber)?.doubleValue, 900.0)
    }

    func testClockSkewMonotonicTimestampOnLastStrategySetter() {
        let future = Date().timeIntervalSince1970 + 600
        let previousAt = AppConfig.lastStrategyAt
        let previousStrategy = AppConfig.lastStrategy
        AppConfig.defaults.set(future, forKey: AppConfig.Key.lastStrategyAt)
        defer {
            if let previousStrategy {
                AppConfig.defaults.set(previousStrategy.rawValue, forKey: AppConfig.Key.lastStrategy)
            } else {
                AppConfig.defaults.removeObject(forKey: AppConfig.Key.lastStrategy)
            }
            AppConfig.defaults.set(previousAt, forKey: AppConfig.Key.lastStrategyAt)
        }

        AppConfig.lastStrategy = .singlePort
        XCTAssertGreaterThan(AppConfig.lastStrategyAt, future)
    }
}
