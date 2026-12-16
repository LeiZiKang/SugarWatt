#if os(macOS)
import Foundation
import Testing
@testable import KangChargeCore

struct MacPowerSnapshotTests {
    private func read(_ telemetry: [String: Any], ac: Bool = true) -> MacPowerSnapshot {
        .decode(["PowerTelemetryData": telemetry], sourceAC: ac)
    }

    @Test func batteryAssist() {
        let t = ["SystemLoad": 40654, "SystemPowerIn": 27918, "BatteryPower": -12736]
        let s = MacPowerSnapshot.decode(["PowerTelemetryData": t, "IsCharging": true,
                                         "CurrentCapacity": 98, "AdapterDetails": ["Watts": 96]],
                                        sourceAC: true, adapterWatts: 30)
        #expect(s == .init(load: 40.654, input: 27.918, net: -12.736, percent: 98, adapter: 30, external: true))
        #expect(s.charging == 0)
        #expect(s.load?.rounded() == 41 && s.input?.rounded() == 28)
        let partial = read(["SystemPowerIn": 27918, "BatteryPower": -12736])
        #expect(partial.estimatedLoad && partial.load?.rounded() == 41)
    }

    @Test func chargingSurplus() {
        let s = read(["SystemLoad": 18400, "SystemPowerIn": 65200, "BatteryPower": 46800])
        #expect(s.load == 18.4 && s.input == 65.2 && s.charging == 46.8)
        #expect(s.load?.rounded() == 18 && s.input?.rounded() == 65)
    }

    @Test func signedCurrent() {
        for value in [NSNumber(value: Int32(-985)), NSNumber(value: Int64(-985)),
                      NSNumber(value: UInt32(bitPattern: -985)), NSNumber(value: UInt64(bitPattern: -985))] {
            let s = MacPowerSnapshot.decode(["Voltage": 12563, "InstantAmperage": value,
                                             "Amperage": 2000], sourceAC: false)
            #expect(s.net == -12.374555 && s.load == 12.374555)
            #expect(s.estimatedLoad && s.estimatedNet && s.input == 0 && !s.estimatedInput)
        }
        #expect(read(["BatteryPower": UInt32(bitPattern: -12736)]).net == -12.736)
        #expect(read(["BatteryPower": UInt64(bitPattern: -12736)]).net == -12.736)
    }

    @Test func unplugged() {
        let s = read(["SystemLoad": 14200, "BatteryPower": -14200], ac: false)
        #expect(s.load == 14.2 && !s.estimatedLoad && s.input == 0)
        let stale = MacPowerSnapshot.decode(["PowerTelemetryData": ["SystemPowerIn": 65000, "SystemLoad": 35000,
                                                                    "BatteryPower": 30000],
                                             "Voltage": 12000, "Amperage": -1500], sourceAC: false, adapterWatts: 65)
        #expect(stale.load == 18 && stale.estimatedLoad && stale.adapter == nil && stale.input == 0)
        #expect(!MacPowerSnapshot.decode(["ExternalConnected": true], sourceAC: false).hasPower)
    }

    @Test func fullOnAC() {
        let s = MacPowerSnapshot.decode(["PowerTelemetryData": ["SystemPowerIn": 9140, "SystemLoad": 9040,
                                                                "BatteryPower": 100]], sourceAC: true, capacity: 100)
        #expect(s.net == 0.1 && s.percent == 100 && s.input == 9.14 && s.load == 9.04)
        #expect(read(["BatteryPower": 0]).charging == 0)
    }

    @Test func estimatedInput() {
        let s = read(["SystemVoltageIn": 19434, "SystemCurrentIn": 1436])
        #expect(s.estimatedInput && s.input == 27.907224 && s.load == nil)
    }

    @Test func unavailable() {
        #expect(MacPowerSnapshot.decode([:]) == .init())
        #expect(!MacPowerSnapshot.decode(["BatteryInstalled": false, "ExternalConnected": false]).hasPower)
        let rated = MacPowerSnapshot.decode(["AdapterDetails": ["Watts": 65]], sourceAC: true)
        #expect(rated.adapter == 65 && !rated.hasPower && rated.charging == nil)
        #expect(!read(["SystemVoltageIn": 0, "SystemCurrentIn": 100]).hasPower)
    }

    @Test func freshnessAndRecovery() {
        var freshness = MacPowerFreshness()
        func stale(_ sample: MacPowerSnapshot, count: Int64?, at date: Date) -> Bool {
            freshness.isStale(sample, count: count, at: date)
        }
        let now = Date()
        let sample = read(["SystemLoad": 10000])
        #expect(!stale(sample, count: 11, at: now))
        #expect(!stale(sample, count: 11, at: now.addingTimeInterval(120)))
        #expect(stale(sample, count: 11, at: now.addingTimeInterval(121)))
        #expect(stale(sample, count: 11, at: now.addingTimeInterval(130)))
        #expect(!stale(sample, count: 12, at: now.addingTimeInterval(131)))
        #expect(!stale(sample, count: nil, at: now.addingTimeInterval(300)))
        #expect(!stale(sample, count: nil, at: now.addingTimeInterval(600)))
    }

    @Test func malformedValues() {
        for raw in [NSNumber(value: true), NSNumber(value: Double.infinity), NSNumber(value: Double.nan),
                    NSNumber(value: -1), NSNumber(value: Int64.max), NSNumber(value: UInt64.max)] {
            let s = read(["SystemLoad": raw, "SystemPowerIn": raw])
            #expect(s.load == nil && s.input == nil)
        }
        #expect(read(["BatteryPower": Int64.min]).net == nil)
    }
}
#endif
