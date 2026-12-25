import Foundation

/// Minimal cloud key-value store abstraction for charging strategy synchronization.
public protocol StrategyCloudStore: AnyObject {
    func dictionary(forKey: String) -> [String: Any]?
    func set(_ aDictionary: [String: Any]?, forKey: String)
    @discardableResult func synchronize() -> Bool
}

extension NSUbiquitousKeyValueStore: StrategyCloudStore {}

extension AppConfig {
    private static let strategyLock = NSLock()

    /// Last mode chosen in SugarWatt. ionbridge-mcp can't report the charger's current mode,
    /// so this is the best we know; it is shared across the user's devices via iCloud KVS and WatchConnectivity.
    public static var lastStrategy: ChargingStrategy? {
        get {
            strategyLock.lock()
            defer { strategyLock.unlock() }
            return defaults.object(forKey: Key.lastStrategy).flatMap { ($0 as? Int).flatMap(ChargingStrategy.init(rawValue:)) }
        }
        set {
            strategyLock.lock()
            let oldRaw = defaults.object(forKey: Key.lastStrategy) as? Int
            defaults.set(newValue?.rawValue, forKey: Key.lastStrategy)
            let now = max(Date().timeIntervalSince1970, defaults.double(forKey: Key.lastStrategyAt) + 0.001)
            defaults.set(now, forKey: Key.lastStrategyAt)
            if let newValue {
                pushStrategyToCloud(newValue, at: now, cloud: strategyCloudStore)
            }
            strategyLock.unlock()
            if let newValue, newValue.rawValue != oldRaw {
                NotificationCenter.default.post(name: strategyDidSyncNotification, object: newValue)
            }
        }
    }

    /// Timestamp of the last local or synced charging mode update (seconds since 1970).
    public static var lastStrategyAt: TimeInterval {
        strategyLock.lock()
        defer { strategyLock.unlock() }
        return defaults.double(forKey: Key.lastStrategyAt)
    }

    /// Posted when a newer mode arrived from another device through iCloud or WatchConnectivity.
    public static let strategyDidSyncNotification = Notification.Name("SugarWatt.StrategyDidSync")
    private static let strategyCloudKey = "sugarwatt.lastStrategy.v1"

    private static var strategyCloudStore: StrategyCloudStore? {
        guard iCloudEnergySyncEnabled, EnergyLedger.hasICloudKVSEntitlement() else { return nil }
        return NSUbiquitousKeyValueStore.default
    }

    private static func pushStrategyToCloud(_ strategy: ChargingStrategy, at time: TimeInterval, cloud: StrategyCloudStore?) {
        guard let cloud else { return }
        cloud.set(["mode": strategy.rawValue, "at": time], forKey: strategyCloudKey)
        cloud.synchronize()
    }

    /// Adopts a remote charging mode when its timestamp is newer than the local copy.
    /// Returns true if the stored strategy changed.
    @discardableResult
    public static func adoptStrategyIfNewer(
        _ strategy: ChargingStrategy,
        at time: TimeInterval,
        pushToCloud: Bool = false,
        in store: UserDefaults = defaults,
        cloud: StrategyCloudStore? = nil
    ) -> Bool {
        guard time.isFinite, time > 0 else { return false }
        strategyLock.lock()
        let localTime = store.double(forKey: Key.lastStrategyAt)
        guard time > localTime else {
            strategyLock.unlock()
            return false
        }
        let changed = (store.object(forKey: Key.lastStrategy) as? Int) != strategy.rawValue
        store.set(strategy.rawValue, forKey: Key.lastStrategy)
        store.set(time, forKey: Key.lastStrategyAt)
        if pushToCloud {
            pushStrategyToCloud(strategy, at: time, cloud: cloud ?? strategyCloudStore)
        }
        strategyLock.unlock()
        if changed {
            NotificationCenter.default.post(name: strategyDidSyncNotification, object: strategy)
        }
        return changed
    }

    /// Reconciles local charging mode with iCloud KVS in both directions.
    /// Returns true if the local stored strategy changed.
    @discardableResult
    public static func syncStrategyWithCloud(
        pullFirst: Bool = true,
        in store: UserDefaults = defaults,
        cloud: StrategyCloudStore? = nil
    ) -> Bool {
        guard let cloud = cloud ?? strategyCloudStore else { return false }
        if pullFirst {
            cloud.synchronize()
        }

        strategyLock.lock()
        let entry = cloud.dictionary(forKey: strategyCloudKey)
        let remoteRaw = (entry?["mode"] as? NSNumber)?.intValue
        let remoteStrategy = remoteRaw.flatMap(ChargingStrategy.init(rawValue:))
        let remoteTime = (entry?["at"] as? NSNumber)?.doubleValue ?? 0

        let localRaw = store.object(forKey: Key.lastStrategy) as? Int
        let localStrategy = localRaw.flatMap(ChargingStrategy.init(rawValue:))
        let localTime = store.double(forKey: Key.lastStrategyAt)

        var notifiedStrategy: ChargingStrategy?
        var changed = false

        if let remoteStrategy, remoteTime.isFinite, remoteTime > localTime {
            changed = localRaw != remoteStrategy.rawValue
            store.set(remoteStrategy.rawValue, forKey: Key.lastStrategy)
            store.set(remoteTime, forKey: Key.lastStrategyAt)
            if changed {
                notifiedStrategy = remoteStrategy
            }
        } else if let localStrategy, localTime > remoteTime {
            pushStrategyToCloud(localStrategy, at: localTime, cloud: cloud)
        } else if let localStrategy, localTime == 0, remoteTime == 0 {
            let backfillTime = 1.0
            store.set(backfillTime, forKey: Key.lastStrategyAt)
            pushStrategyToCloud(localStrategy, at: backfillTime, cloud: cloud)
        } else if let remoteStrategy, remoteTime == localTime, remoteTime > 0, localStrategy != remoteStrategy {
            changed = true
            store.set(remoteStrategy.rawValue, forKey: Key.lastStrategy)
            notifiedStrategy = remoteStrategy
        }
        strategyLock.unlock()

        if let notifiedStrategy {
            NotificationCenter.default.post(name: strategyDidSyncNotification, object: notifiedStrategy)
        }
        return changed
    }

    /// Adopts the iCloud copy when it is newer than the local one, or pushes newer local state.
    @discardableResult
    public static func mergeStrategyFromCloud() -> Bool {
        syncStrategyWithCloud(pullFirst: true)
    }
}
