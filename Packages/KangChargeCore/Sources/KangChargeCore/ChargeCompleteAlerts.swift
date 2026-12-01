import Foundation
import UserNotifications

/// Spots a port that has finished charging: it charged at a real rate, then settled into a
/// trickle for a while (or its USB-PD battery reading reached 100 %). Pure logic, no I/O.
public struct ChargeCompleteDetector: Sendable {
    public struct Event: Equatable, Sendable {
        public let portIndex: Int
        public let portName: String
        public let deviceName: String?
        public let watts: Double
        public let sessionWh: Double?
    }

    /// The port must first charge at or above this rate…
    public var chargingWatts: Double = 7.5
    /// …then hold below this rate (but stay plugged in)…
    public var trickleWatts: Double = 3
    /// …for this long.
    public var settleTime: TimeInterval = 120
    /// Below this a port counts as unplugged, which resets it.
    public var unpluggedWatts: Double = 0.3
    /// A gap between readings longer than this restarts the settle timer (app was suspended).
    public var maxGap: TimeInterval = 10 * 60

    private struct PortState: Sendable {
        var sawCharging = false
        var trickleSince: Date?
        var notified = false
        var lastSeen: Date?
    }

    private var ports: [Int: PortState] = [:]

    public init() {}

    /// Feeds one reading; returns the ports that just finished. Each charge fires at most once.
    /// - Parameter batteries: fresh USB-PD battery fractions (port index → 0…1), if known.
    public mutating func ingest(_ snapshot: ChargerSnapshot, batteries: [Int: Double] = [:], at date: Date = .now) -> [Event] {
        var events: [Event] = []
        for port in snapshot.ports {
            var state = ports[port.index] ?? PortState()
            if let last = state.lastSeen, date.timeIntervalSince(last) > maxGap {
                state.trickleSince = nil
            }
            state.lastSeen = date

            if !port.enabled || port.power < unpluggedWatts {
                state = PortState(lastSeen: date)
            } else if state.sawCharging, !state.notified, let battery = batteries[port.index], battery >= 0.995 {
                state.notified = true
                events.append(Self.event(for: port))
            } else if port.power >= chargingWatts {
                state.sawCharging = true
                state.trickleSince = nil
                state.notified = false
            } else if port.power < trickleWatts {
                if state.sawCharging, !state.notified {
                    let since = state.trickleSince ?? date
                    state.trickleSince = since
                    if date.timeIntervalSince(since) >= settleTime {
                        state.notified = true
                        events.append(Self.event(for: port))
                    }
                }
            } else {
                state.trickleSince = nil
            }
            ports[port.index] = state
        }
        return events
    }

    private static func event(for port: PortSnapshot) -> Event {
        Event(
            portIndex: port.index,
            portName: port.name,
            deviceName: port.deviceName.flatMap { $0.isEmpty ? nil : $0 },
            watts: port.power,
            sessionWh: port.sessionChargeMwh.map { $0 / 1000 }
        )
    }
}

/// Optional local notification when a device on a port finishes charging (Mac + iPhone).
/// Off by default; works while the app is polling the charger.
@MainActor
public final class ChargeCompleteAlerts {
    public static let shared = ChargeCompleteAlerts()

    private static let enabledKey = "chargeCompleteAlerts.v1"
    private var detector = ChargeCompleteDetector()

    public var isEnabled: Bool {
        get { AppConfig.defaults.bool(forKey: Self.enabledKey) }
        set {
            AppConfig.defaults.set(newValue, forKey: Self.enabledKey)
            if !newValue { detector = ChargeCompleteDetector() }
        }
    }

    private init() {}

    /// Turns alerts on after asking for notification permission. Returns whether they are on.
    @discardableResult
    public func enable() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
        isEnabled = granted
        return granted
    }

    /// Call with every fresh (non-demo) reading.
    public func process(_ snapshot: ChargerSnapshot, batteries: [Int: Double] = [:], at date: Date = .now) {
        guard isEnabled else { return }
        for event in detector.ingest(snapshot, batteries: batteries, at: date) {
            post(event)
        }
    }

    private func post(_ event: ChargeCompleteDetector.Event) {
        let content = UNMutableNotificationContent()
        content.title = Self.title(for: event)
        content.body = Self.body(for: event)
        content.sound = .default
        content.threadIdentifier = "charge-complete"
        let request = UNNotificationRequest(identifier: "charge-complete-\(event.portIndex)", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    static func title(for event: ChargeCompleteDetector.Event) -> String {
        if let device = event.deviceName {
            return String(localized: "\(device) is charged", bundle: .module)
        }
        return String(localized: "Port \(event.portName) finished charging", bundle: .module)
    }

    static func body(for event: ChargeCompleteDetector.Event) -> String {
        let watts = event.watts.formatted(.number.precision(.fractionLength(1)))
        if let wh = event.sessionWh, wh >= 0.1 {
            let energy = wh.formatted(.number.precision(.fractionLength(1)))
            return String(localized: "\(event.portName) is down to \(watts) W after adding \(energy) Wh.", bundle: .module)
        }
        return String(localized: "\(event.portName) is down to a \(watts) W trickle.", bundle: .module)
    }
}
