import Foundation
import IOKit
import IOKit.ps
import KangChargeCore

struct MacPowerReading: Sendable {
    let snapshot: MacPowerSnapshot
    let count: Int64?
    let readAt: Date
}

enum MacPowerReader {
    static func read() -> MacPowerReading {
        let properties = batteryProperties()
        let source = internalBattery()
        let adapter = IOPSCopyExternalPowerAdapterDetails()?.takeRetainedValue() as? [String: Any]
        let snapshot = MacPowerSnapshot.decode(properties, sourceAC: source.ac,
                                               capacity: source.percent, adapterWatts: adapter?["Watts"])
        let telemetry = properties["PowerTelemetryData"] as? [String: Any]
        let count = (telemetry?["SystemLoadAccumulatorCount"] as? NSNumber)?.int64Value
        return MacPowerReading(snapshot: snapshot, count: count, readAt: .now)
    }

    private static func batteryProperties() -> [String: Any] {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return [:] }
        defer { IOObjectRelease(service) }
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS
        else { return [:] }
        return properties?.takeRetainedValue() as? [String: Any] ?? [:]
    }

    private static func internalBattery() -> (ac: Bool?, percent: Int?) {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
        else { return (nil, nil) }
        for source in sources {
            guard let d = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  d[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  d[kIOPSIsPresentKey] as? Bool == true else { continue }
            let ac: Bool?
            switch d[kIOPSPowerSourceStateKey] as? String {
            case kIOPSACPowerValue: ac = true
            case kIOPSBatteryPowerValue: ac = false
            default: ac = nil
            }
            var percent: Int?
            if let current = d[kIOPSCurrentCapacityKey] as? Int, let maximum = d[kIOPSMaxCapacityKey] as? Int,
               maximum > 0, (0...maximum).contains(current) {
                percent = Int((Double(current) / Double(maximum) * 100).rounded())
            }
            return (ac, percent)
        }
        return (nil, nil)
    }
}
