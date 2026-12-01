import XCTest
@testable import KangChargeCore

final class ChargeCompleteDetectorTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshot(_ watts: Double, enabled: Bool = true) -> ChargerSnapshot {
        ChargerSnapshot(
            deviceName: "Desk", modelName: "CP-02S", maxPower: 160,
            ports: [PortSnapshot(index: 2, name: "C1", connector: "USB-C", maxPower: 140, enabled: enabled,
                                 power: watts, voltage: 20, current: watts / 20, deviceName: "iPhone",
                                 sessionChargeMwh: 12_500)],
            fetchedAt: start
        )
    }

    /// Feeds (seconds offset, watts) readings and returns every event fired.
    private func run(_ readings: [(TimeInterval, Double)], detector: inout ChargeCompleteDetector) -> [ChargeCompleteDetector.Event] {
        readings.flatMap { detector.ingest(snapshot($0.1), at: start.addingTimeInterval($0.0)) }
    }

    func testFiresOnceAfterChargingThenSettledTrickle() {
        var detector = ChargeCompleteDetector()
        let events = run([(0, 20), (60, 18), (120, 1.5), (180, 1.4), (240, 1.2), (300, 1.1), (360, 1.0)], detector: &detector)
        XCTAssertEqual(events.count, 1)
        XCTAssertEqual(events.first?.portName, "C1")
        XCTAssertEqual(events.first?.deviceName, "iPhone")
        XCTAssertEqual(events.first?.sessionWh ?? 0, 12.5, accuracy: 0.001)
    }

    func testNoAlertWithoutRealChargingFirst() {
        var detector = ChargeCompleteDetector()
        XCTAssertTrue(run([(0, 1.5), (200, 1.5), (400, 1.5)], detector: &detector).isEmpty)
    }

    func testUnplugIsNotFull() {
        var detector = ChargeCompleteDetector()
        XCTAssertTrue(run([(0, 20), (60, 0), (300, 0), (600, 0)], detector: &detector).isEmpty)
    }

    func testBriefDipDoesNotFire() {
        var detector = ChargeCompleteDetector()
        XCTAssertTrue(run([(0, 20), (60, 2), (120, 15), (180, 2), (240, 15)], detector: &detector).isEmpty)
    }

    func testLongGapRestartsSettleTimer() {
        var detector = ChargeCompleteDetector()
        // Trickle seen once, then the app was suspended for 30 min: the timer starts again.
        XCTAssertTrue(run([(0, 20), (60, 1.5), (1_860, 1.5)], detector: &detector).isEmpty)
        XCTAssertEqual(detector.ingest(snapshot(1.5), at: start.addingTimeInterval(2_000)).count, 1)
    }

    func testBatteryFullFiresImmediately() {
        var detector = ChargeCompleteDetector()
        _ = detector.ingest(snapshot(25), at: start)
        let events = detector.ingest(snapshot(9), batteries: [2: 1.0], at: start.addingTimeInterval(30))
        XCTAssertEqual(events.count, 1)
    }

    func testRechargeAfterReplugFiresAgain() {
        var detector = ChargeCompleteDetector()
        let first = run([(0, 20), (60, 1.5), (200, 1.5)], detector: &detector)
        let second = run([(260, 0), (300, 20), (360, 1.5), (500, 1.5)], detector: &detector)
        XCTAssertEqual(first.count, 1)
        XCTAssertEqual(second.count, 1)
    }
}
