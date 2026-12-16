#if os(macOS)
import Foundation
import CoreFoundation

/// One read, in watts. Positive net power charges the battery.
public struct MacPowerSnapshot: Sendable, Equatable {
    public var load, input, net: Double?
    public var percent, adapter: Int?
    public var external: Bool?
    public var estimatedLoad = false
    public var estimatedInput = false
    public var estimatedNet = false
    public var charging: Double? { net.map { max(0, $0) } }
    public var hasPower: Bool { load != nil || input != nil || net != nil }

    public init(load: Double? = nil, input: Double? = nil, net: Double? = nil,
                percent: Int? = nil, adapter: Int? = nil, external: Bool? = nil) {
        self.load = load
        self.input = input
        self.net = net
        self.percent = percent
        self.adapter = adapter
        self.external = external
    }

    public static func decode(_ properties: [String: Any], sourceAC: Bool? = nil,
                              capacity: Int? = nil, adapterWatts: Any? = nil) -> Self {
        let registryAC = properties["ExternalConnected"] as? Bool
        let installed = properties["BatteryInstalled"] as? Bool
        let adapter = integer(adapterWatts, in: 1...999)
            ?? integer((properties["AdapterDetails"] as? [String: Any])?["Watts"], in: 1...999)
        guard installed != false, installed == true || sourceAC != nil || properties["PowerTelemetryData"] != nil else {
            return Self(adapter: adapter)
        }
        let percent = capacity.flatMap { (0...100).contains($0) ? $0 : nil }
            ?? integer(properties["CurrentCapacity"], in: 0...100)
        if let sourceAC, let registryAC, sourceAC != registryAC {
            return Self(percent: percent)
        }
        let ac = sourceAC ?? registryAC
        var result = Self(percent: percent, adapter: ac == false ? nil : adapter, external: ac)
        let t = properties["PowerTelemetryData"] as? [String: Any] ?? [:]
        let directInput = integer(t["SystemPowerIn"], in: 0...999_000)
        let directNet = integer(t["BatteryPower"], in: -999_000...999_000)
        let current = integer(properties["InstantAmperage"], in: -100_000...100_000)
            ?? integer(properties["Amperage"], in: -100_000...100_000)
        let battery = product(properties["Voltage"], current)
        // A previous AC batch can survive unplugging. Never reuse its load or net.
        let oldAC = ac == false && ((directInput ?? 0) > 0 || (directNet ?? 0) > 0)
        if !oldAC {
            result.load = integer(t["SystemLoad"], in: 0...999_000).map { Double($0) / 1000 }
            result.net = directNet.map { Double($0) / 1000 }
        }
        if result.net == nil, let battery, ac != false || battery < 0 {
            result.net = battery
            result.estimatedNet = true
        }
        if ac == false {
            result.input = 0
        } else if let directInput {
            result.input = Double(directInput) / 1000
        } else if ac == true, let input = product(t["SystemVoltageIn"], integer(t["SystemCurrentIn"], in: 0...100_000)) {
            result.input = input
            result.estimatedInput = true
        }
        if result.load == nil, let input = result.input, let net = result.net,
           ac != false || net < 0, (0...999).contains(input - net) {
            result.load = input - net
            result.estimatedLoad = true
        }
        return result
    }

    private static func product(_ voltage: Any?, _ current: Int?) -> Double? {
        guard let mv = integer(voltage, in: 1...60_000), let current else { return nil }
        let watts = Double(mv) * Double(current) / 1_000_000
        return abs(watts) <= 999 ? watts : nil
    }

    // Only signed fields accept unsigned two's-complement representations.
    private static func integer(_ raw: Any?, in range: ClosedRange<Int>) -> Int? {
        guard let n = raw as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
              !["d", "f"].contains(String(cString: n.objCType)) else { return nil }
        var value = n.int64Value
        if range.lowerBound < 0, value > Int32.max, let bits = UInt32(exactly: value) {
            value = Int64(Int32(bitPattern: bits))
        }
        guard let int = Int(exactly: value), range.contains(int) else { return nil }
        return int
    }
}
#endif
