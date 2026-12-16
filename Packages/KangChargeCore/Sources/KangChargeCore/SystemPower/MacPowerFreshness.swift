#if os(macOS)
import Foundation

/// Polls can return a cached batch. Constant wattage alone does not imply stale data.
public struct MacPowerFreshness: Sendable {
    private var lastCount: Int64?
    private var lastChange: Date?
    private var external: Bool?

    public init() {}

    public mutating func isStale(_ power: MacPowerSnapshot, count: Int64?, at date: Date) -> Bool {
        guard power.hasPower, let count else {
            self = Self()
            return false
        }
        if count != lastCount || external != power.external {
            lastChange = date
            lastCount = count
            external = power.external
        }
        return date.timeIntervalSince(lastChange ?? date) > 120
    }
}
#endif
