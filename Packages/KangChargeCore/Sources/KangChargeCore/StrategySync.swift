import Foundation

extension AppConfig {
    /// Last mode chosen in SugarWatt. ionbridge-mcp can't report the charger's current mode,
    /// so this is the best we know; it is shared across the user's devices via iCloud KVS and WatchConnectivity.
    public static var lastStrategy: ChargingStrategy? {
        get { defaults.object(forKey: Key.lastStrategy).flatMap { ($0 as? Int).flatMap(ChargingStrategy.init(rawValue:)) } }
        set {
            defaults.set(newValue?.rawValue, forKey: Key.lastStrategy)
            let now = Date().timeIntervalSince1970
            defaults.set(now, forKey: Key.lastStrategyAt)
            if let newValue { pushStrategyToCloud(newValue, at: now) }
        }
    }

    /// Timestamp of the last local or synced charging mode update (seconds since 1970).
    public static var lastStrategyAt: TimeInterval {
        defaults.double(forKey: Key.lastStrategyAt)
    }

    /// Posted when a newer mode arrived from another device through iCloud or WatchConnectivity.
    public static let strategyDidSyncNotification = Notification.Name("SugarWatt.StrategyDidSync")
    private static let strategyCloudKey = "sugarwatt.lastStrategy.v1"

    private static var strategyCloudStore: NSUbiquitousKeyValueStore? {
        guard iCloudEnergySyncEnabled, EnergyLedger.hasICloudKVSEntitlement() else { return nil }
        return .default
    }

    private static func pushStrategyToCloud(_ strategy: ChargingStrategy, at time: TimeInterval) {
        strategyCloudStore?.set(["mode": strategy.rawValue, "at": time], forKey: strategyCloudKey)
    }

    /// Adopts a remote charging mode when its timestamp is newer than the local copy.
    /// Returns true if the stored strategy changed.
    @discardableResult
    public static func adoptStrategyIfNewer(
        _ strategy: ChargingStrategy,
        at time: TimeInterval,
        pushToCloud: Bool = false,
        in store: UserDefaults = defaults
    ) -> Bool {
        guard time.isFinite, time > 0, time > store.double(forKey: Key.lastStrategyAt) else { return false }
        let changed = (store.object(forKey: Key.lastStrategy) as? Int) != strategy.rawValue
        store.set(strategy.rawValue, forKey: Key.lastStrategy)
        store.set(time, forKey: Key.lastStrategyAt)
        if pushToCloud { pushStrategyToCloud(strategy, at: time) }
        if changed {
            NotificationCenter.default.post(name: strategyDidSyncNotification, object: strategy)
        }
        return changed
    }

    /// Adopts the iCloud copy when it is newer than the local one. Returns true if it changed.
    @discardableResult
    public static func mergeStrategyFromCloud() -> Bool {
        guard let entry = strategyCloudStore?.dictionary(forKey: strategyCloudKey),
              let raw = entry["mode"] as? Int, let strategy = ChargingStrategy(rawValue: raw),
              let time = entry["at"] as? Double else { return false }
        return adoptStrategyIfNewer(strategy, at: time)
    }
}
