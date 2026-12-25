import UIKit
import WatchConnectivity
import KangChargeCore

/// Sends only configuration; the watch fetches its own charger readings.
/// Holds no mutable state, so it is safe to share across threads.
final class WatchSync: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchSync()
    private override init() {
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
        NotificationCenter.default.addObserver(self, selector: #selector(push),
                                               name: UIApplication.didBecomeActiveNotification, object: nil)
    }

    @objc func push() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated, session.isPaired, session.isWatchAppInstalled else { return }
        var context: [String: Any] = [
            "serverURL": AppConfig.serverURL?.absoluteString ?? "",
            "demo": ChargerSource.isDemo,
            "nickname": AppConfig.customDeviceName ?? "",
            "iCloudSync": AppConfig.iCloudEnergySyncEnabled,
        ]
        if !ChargerSource.isDemo, let strategy = AppConfig.lastStrategy, AppConfig.lastStrategyAt > 0 {
            context["lastStrategy"] = strategy.rawValue
            context["lastStrategyAt"] = AppConfig.lastStrategyAt
        }
        try? session.updateApplicationContext(context)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        guard activationState == .activated else { return }
        if !session.receivedApplicationContext.isEmpty {
            receive(session.receivedApplicationContext)
        }
        push()
    }
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }
    func sessionWatchStateDidChange(_ session: WCSession) { push() }
    func sessionDidBecomeInactive(_ session: WCSession) {}
    func sessionDidDeactivate(_ session: WCSession) { session.activate() }

    private func receive(_ context: [String: Any]) {
        guard !ChargerSource.isDemo,
              let raw = (context["lastStrategy"] as? NSNumber)?.intValue,
              let strategy = ChargingStrategy(rawValue: raw),
              let time = (context["lastStrategyAt"] as? NSNumber)?.doubleValue else { return }
        // Relay a newer mode chosen on Apple Watch to iCloud KVS too, so Mac stays in sync
        // even when the watch only had a Bluetooth link through the iPhone.
        AppConfig.adoptStrategyIfNewer(strategy, at: time, pushToCloud: true)
    }
}
