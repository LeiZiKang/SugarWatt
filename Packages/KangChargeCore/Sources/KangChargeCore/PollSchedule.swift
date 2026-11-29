import Foundation

/// Polling rhythm shared by the macOS store and the iOS model:
/// fast while the app is in front, slower when idle, and backing off while the charger
/// keeps failing so an offline charger isn't hammered (and the UI warns only once).
public struct PollSchedule: Sendable, Equatable {
    public var activeInterval: Double
    public var idleInterval: Double
    public private(set) var consecutiveFailures = 0

    public init(activeInterval: Double = 3, idleInterval: Double = 8) {
        self.activeInterval = activeInterval
        self.idleInterval = idleInterval
    }

    /// Records a poll result. Returns `true` only for the first failure after being online,
    /// which is the moment to tell the user the charger went offline.
    @discardableResult
    public mutating func record(success: Bool) -> Bool {
        if success {
            consecutiveFailures = 0
            return false
        }
        consecutiveFailures += 1
        return consecutiveFailures == 1
    }

    /// Seconds to wait before the next poll.
    public func nextDelay(isActive: Bool) -> Double {
        switch consecutiveFailures {
        case 0: return isActive ? activeInterval : idleInterval
        case 1...3: return max(10, isActive ? activeInterval : idleInterval)
        default: return 30
        }
    }

    public mutating func reset() { consecutiveFailures = 0 }
}
