import Foundation
import ActivityKit
import KangChargeCore

/// Starts, updates and ends the charging Live Activity from the app's polling loop.
/// Live Activities can only be started while the app is in the foreground; without a push
/// server they refresh whenever the app polls (foreground or background refresh), and a
/// stale date dims them if the app hasn't updated them for a while.
@MainActor
final class LiveActivityController {
    static let shared = LiveActivityController()

    static let enabledKey = "sugarwatt.liveActivity.enabled"
    static var isEnabled: Bool {
        UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true
    }

    private var lastPushed: ChargingActivityAttributes.ContentState?
    private var lastPushDate = Date.distantPast

    private var current: Activity<ChargingActivityAttributes>? {
        Activity<ChargingActivityAttributes>.activities.first
    }

    /// Call after every successful poll.
    func update(snapshot: ChargerSnapshot, strategy: ChargingStrategy?) {
        guard Self.isEnabled, ActivityAuthorizationInfo().areActivitiesEnabled else {
            endAll()
            return
        }
        // Stamp the reading's own time, so the "x min ago" label reflects the data, not the push.
        let state = ChargingActivityAttributes.ContentState(snapshot: snapshot, strategy: strategy, at: snapshot.fetchedAt)
        guard state.chargingCount > 0 else {
            endAll(finalState: state)
            return
        }
        let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(15 * 60))
        if let activity = current {
            // Throttle: push on a visible change or at least every 30 s.
            let changed = lastPushed.map {
                abs($0.totalWatts - state.totalWatts) >= 1 || $0.chargingCount != state.chargingCount || $0.modeRaw != state.modeRaw
            } ?? true
            guard changed || Date().timeIntervalSince(lastPushDate) >= 30 else { return }
            remember(state)
            let id = activity.id
            Task {
                // Look the activity up inside the task: `Activity` isn't Sendable.
                for running in Activity<ChargingActivityAttributes>.activities where running.id == id {
                    await running.update(content)
                }
            }
        } else {
            let attributes = ChargingActivityAttributes(chargerName: snapshot.deviceName, maxWatts: snapshot.maxPower)
            do {
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
                remember(state)
            } catch {
                // Not allowed right now (e.g. app in background); try again on the next poll.
            }
        }
    }

    /// Ends every running charging activity (charging stopped, disconnected, or turned off).
    func endAll(finalState: ChargingActivityAttributes.ContentState? = nil) {
        guard !Activity<ChargingActivityAttributes>.activities.isEmpty else { return }
        lastPushed = nil
        let content = finalState.map { ActivityContent(state: $0, staleDate: nil) }
        Task {
            for running in Activity<ChargingActivityAttributes>.activities {
                await running.end(content, dismissalPolicy: .after(.now.addingTimeInterval(5 * 60)))
            }
        }
    }

    /// Forces the next poll to push, so a new Lock Screen style shows up right away.
    func redrawOnNextPoll() {
        lastPushed = nil
        lastPushDate = .distantPast
    }

    private func remember(_ state: ChargingActivityAttributes.ContentState) {
        lastPushed = state
        lastPushDate = .now
    }
}
