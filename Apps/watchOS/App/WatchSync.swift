import WatchConnectivity
import WidgetKit
import KangChargeCore

final class WatchSync: NSObject, WCSessionDelegate, @unchecked Sendable {
    private let model: WatchModel

    @MainActor init(model: WatchModel) {
        self.model = model
        super.init()
        guard WCSession.isSupported() else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    func pushStrategy(_ strategy: ChargingStrategy, at time: TimeInterval) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        try? session.updateApplicationContext([
            "lastStrategy": strategy.rawValue,
            "lastStrategyAt": time,
        ])
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if activationState == .activated, !session.receivedApplicationContext.isEmpty {
            receive(session.receivedApplicationContext)
        }
    }
    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        receive(applicationContext)
    }
    private func receive(_ context: [String: Any]) {
        guard let demo = context["demo"] as? Bool else { return }
        let url = (context["serverURL"] as? String).flatMap(AppConfig.validatedServerURL)
        let nickname = context["nickname"] as? String
        let iCloudSync = context["iCloudSync"] as? Bool
        let strategy = (context["lastStrategy"] as? NSNumber).flatMap { ChargingStrategy(rawValue: $0.intValue) }
        let strategyAt = (context["lastStrategyAt"] as? NSNumber)?.doubleValue
        let model = self.model // capture the main-actor model, not the delegate
        Task { @MainActor in
            await model.applyConfiguration(
                url: url,
                demo: demo,
                nickname: nickname,
                iCloudSync: iCloudSync,
                strategy: strategy,
                strategyAt: strategyAt
            )
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
