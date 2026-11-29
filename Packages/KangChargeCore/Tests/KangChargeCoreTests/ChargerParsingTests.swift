import XCTest
@testable import KangChargeCore

/// Decoding tests for the charger's ionbridge-mcp responses (snake_case JSON), the snapshot
/// builder, MCP URL extraction and the shared polling schedule. Fixtures mirror the tool
/// payload shapes the app decodes; update them if the firmware changes a field.
final class ChargerParsingTests: XCTestCase {
    private func decode<T: Decodable>(_ type: T.Type, _ json: String) throws -> T {
        try JSONDecoder.snakeCase.decode(T.self, from: Data(json.utf8))
    }

    // MARK: Port details

    func testPortDetailsDecodeAndDerivedValues() throws {
        let response = try decode(PortDetailsResponse.self, """
        {"ports":[
          {"port":1,"connected":true,"die_temperature":"Warm","fc_protocol":"PD","iout_ma":3120,"vout_mv":20000,
           "vin_mv":20100,"session_charge_mwh":26140,"session_id":7,"device_name_en":"MacBook Pro","device_name_zh":"MacBook Pro"},
          {"port":5,"connected":false}
        ]}
        """)
        XCTAssertEqual(response.ports.count, 2)
        let c1 = try XCTUnwrap(response.ports.first)
        XCTAssertEqual(c1.voltage, 20.0, accuracy: 0.001)
        XCTAssertEqual(c1.current, 3.12, accuracy: 0.001)
        XCTAssertEqual(c1.power, 62.4, accuracy: 0.001)
        XCTAssertEqual(c1.fcProtocol, "PD")
        XCTAssertEqual(c1.sessionId, 7)
        XCTAssertNotNil(c1.deviceName)
        // Missing readings decode as nil and derive to zero, never crash.
        XCTAssertEqual(response.ports[1].power, 0)
        XCTAssertNil(response.ports[1].deviceName)
    }

    func testUnknownFieldsAreIgnored() throws {
        let response = try decode(PortDetailsResponse.self, #"{"ports":[{"port":2,"vout_mv":9000,"iout_ma":2000,"new_firmware_field":"x"}],"extra":1}"#)
        XCTAssertEqual(response.ports.first?.power ?? 0, 18, accuracy: 0.001)
    }

    // MARK: Status, thermal, display

    func testChargingStatusBitmaskMapsPorts() throws {
        let status = try decode(ChargingStatus.self, #"{"status_bitmask":11}"#) // 0b01011 → ports 1, 2, 4
        XCTAssertTrue(status.isOn(1))
        XCTAssertTrue(status.isOn(2))
        XCTAssertFalse(status.isOn(3))
        XCTAssertTrue(status.isOn(4))
        XCTAssertFalse(status.isOn(5))
    }

    func testTemperatureAndDisplayConfigDecode() throws {
        let thermal = try decode(TemperatureModeResponse.self, #"{"mode":1,"mode_name":"temperature"}"#)
        XCTAssertEqual(TemperatureMode(rawValue: thermal.mode), .temperature)

        let display = try decode(DisplayConfig.self, #"{"level":"中","display_mode":"功率显示优先","idle_display":"时钟","hourly_chime":true}"#)
        XCTAssertEqual(DisplayLevel(rawValue: display.level ?? ""), .medium)
        XCTAssertEqual(StatusDisplayMode(rawValue: display.displayMode ?? ""), .power)
        XCTAssertEqual(display.hourlyChime, true)
    }

    // MARK: PD status

    func testPDStatusBatteryFraction() throws {
        let response = try decode(PDStatusResponse.self, """
        {"ports":[
          {"port":1,"has_battery":true,"battery_present_capacity":780,"battery_last_full_charge_capacity":1000,"battery_design_capacity":1200,
           "operating_voltage":2000,"operating_current":325,"has_emarker":true,"cable_max_vbus_current":"5A"},
          {"port":2,"has_battery":true,"battery_present_capacity":50,"battery_design_capacity":0},
          {"port":3,"has_battery":false}
        ]}
        """)
        XCTAssertEqual(response.ports[0].batteryFraction ?? -1, 0.78, accuracy: 0.0001) // prefers last full charge
        XCTAssertEqual(response.ports[0].requestedVoltage ?? 0, 20, accuracy: 0.001)
        XCTAssertEqual(response.ports[0].requestedCurrent ?? 0, 3.25, accuracy: 0.001)
        XCTAssertNil(response.ports[1].batteryFraction) // zero capacity is not a reading
        XCTAssertNil(response.ports[2].batteryFraction)
    }

    // MARK: Machine facts + snapshot

    func testMachineFactsAndSnapshotBuilder() throws {
        let facts = try decode(MachineFacts.self, """
        {"product_family":"CP02","brand_en":"CANDYSIGN","friendly_name_en":"CoCan","max_power_budget":160,
         "ports":[{"index":2,"name":"C2","connector_type":"C","power":140},
                  {"index":1,"name":"C1","connector_type":"C","power":140},
                  {"index":5,"name":"A","power":60}]}
        """)
        XCTAssertEqual(facts.maxPowerBudget, 160)

        let details = [
            PortDetail(port: 1, ioutMa: 3000, voutMv: 20000),
            PortDetail(port: 2, ioutMa: 2000, voutMv: 9000),
        ]
        let status = ChargingStatus(statusBitmask: 0b00001) // only C1 on
        let date = Date(timeIntervalSince1970: 1_764_150_000)
        let snapshot = ChargerAPI.makeSnapshot(facts: facts, details: details, status: status,
                                               temperatureMode: 0, previous: nil, date: date, recordEnergy: false)

        XCTAssertEqual(snapshot.ports.map(\.index), [1, 2, 5], "ports are sorted by index")
        XCTAssertEqual(snapshot.ports[0].power, 60, accuracy: 0.001)
        XCTAssertTrue(snapshot.ports[0].enabled)
        XCTAssertFalse(snapshot.ports[1].enabled)
        XCTAssertEqual(snapshot.ports[1].power, 0, "a port that is off reports 0 W even if a reading came back")
        XCTAssertEqual(snapshot.ports[2].connector, "A", "connector falls back to the port name")
        XCTAssertEqual(snapshot.totalPower, 60, accuracy: 0.001)
        XCTAssertEqual(snapshot.history.last?.watts ?? 0, 60, accuracy: 0.001)
    }

    func testHistoryKeepsOnlyTwoHours() {
        let now = Date(timeIntervalSince1970: 1_764_150_000)
        let old = PowerPoint(date: now.addingTimeInterval(-3 * 3600), watts: 10)
        let recent = PowerPoint(date: now.addingTimeInterval(-600), watts: 20)
        let history = SnapshotStore.appendingHistory([old, recent], watts: 30, at: now)
        XCTAssertFalse(history.contains(old))
        XCTAssertTrue(history.contains(recent))
        XCTAssertEqual(history.last?.watts, 30)
    }

    // MARK: MCP URL extraction

    func testExtractsSSEURLFromCopiedText() throws {
        let text = """
        把这段发给你的 AI：先读 https://mcp.thecandysign.com/docs/SKILL.md，然后连接
        https://mcp.thecandysign.com/u/abc123/sse。我的充电器名字是「书桌充电器」。
        """
        let result = try XCTUnwrap(AppConfig.extractMCPInput(from: text))
        XCTAssertEqual(result.url.absoluteString, "https://mcp.thecandysign.com/u/abc123/sse")
        XCTAssertEqual(result.suggestedNickname, "书桌充电器")
        XCTAssertTrue(result.extractedFromText)
    }

    func testBareURLAndRejectsGarbage() throws {
        let bare = try XCTUnwrap(AppConfig.extractMCPInput(from: "  https://example.com/x/sse  "))
        XCTAssertEqual(bare.url.absoluteString, "https://example.com/x/sse")
        XCTAssertFalse(bare.extractedFromText)
        XCTAssertNil(AppConfig.extractMCPInput(from: "no link here"))
        XCTAssertNil(AppConfig.extractMCPInput(from: "ftp://example.com/sse"))
    }

    // MARK: Poll schedule

    func testPollScheduleBacksOffAndWarnsOnce() {
        var schedule = PollSchedule(activeInterval: 3, idleInterval: 8)
        XCTAssertEqual(schedule.nextDelay(isActive: true), 3)
        XCTAssertEqual(schedule.nextDelay(isActive: false), 8)

        XCTAssertTrue(schedule.record(success: false), "first failure warns")
        XCTAssertEqual(schedule.nextDelay(isActive: true), 10)
        XCTAssertFalse(schedule.record(success: false), "later failures stay quiet")
        schedule.record(success: false)
        schedule.record(success: false)
        XCTAssertEqual(schedule.nextDelay(isActive: true), 30)

        XCTAssertFalse(schedule.record(success: true))
        XCTAssertEqual(schedule.nextDelay(isActive: true), 3)
        XCTAssertTrue(schedule.record(success: false), "warns again after recovering")
    }
}
