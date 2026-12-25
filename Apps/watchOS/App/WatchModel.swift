import SwiftUI
import WidgetKit
import KangChargeCore

@MainActor
final class WatchModel: ObservableObject {
    @Published var snapshot = SnapshotStore.load()
    @Published var energySummary: EnergySummary = ChargerSource.currentEnergySummary(weeks: 4)
    @Published var isConfigured: Bool = {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-kcDemo") {
            ChargerSource.isDemo = true
            SnapshotStore.save(KCDemo.snapshot())
        }
        #endif
        return ChargerSource.isConfigured
    }()
    @Published var isOnline = false
    @Published var busyPorts: Set<Int> = []
    @Published var currentStrategy: ChargingStrategy = AppConfig.lastStrategy ?? .fast
    @Published var isSwitchingStrategy = false
    @Published var errorMessage: String?
    private var isPreviewDemo = false
    private var polling: Task<Void, Never>?
    private var fetchTask: Task<ChargerSnapshot, Error>?
    private var controlTask: Task<Void, Error>?
    private var active = false
    private var generation = 0
    private var sync: WatchSync?
    // Written once on the main actor; read only in deinit, when no other references remain.
    nonisolated(unsafe) private var ledgerObserver: NSObjectProtocol?
    nonisolated(unsafe) private var strategyObserver: NSObjectProtocol?

    init(previewDemo: Bool = false) {
        self.isPreviewDemo = previewDemo
        if previewDemo {
            self.snapshot = KCDemo.snapshot()
            self.energySummary = KCDemo.energySummary(weeks: 4)
            self.isConfigured = true
            self.isOnline = true
            self.currentStrategy = .fast
            return
        }
        ledgerObserver = NotificationCenter.default.addObserver(
            forName: EnergyLedger.didUpdateNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !ChargerSource.isDemo else { return }
                self.energySummary = ChargerSource.currentEnergySummary(weeks: 4)
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        strategyObserver = NotificationCenter.default.addObserver(
            forName: AppConfig.strategyDidSyncNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !ChargerSource.isDemo else { return }
                if let synced = AppConfig.lastStrategy {
                    self.currentStrategy = synced
                }
                WidgetCenter.shared.reloadAllTimelines()
            }
        }
        if !ChargerSource.isDemo, let synced = AppConfig.lastStrategy {
            self.currentStrategy = synced
        }
    }

    deinit {
        if let ledgerObserver { NotificationCenter.default.removeObserver(ledgerObserver) }
        if let strategyObserver { NotificationCenter.default.removeObserver(strategyObserver) }
    }

    func setActive(_ active: Bool) {
        self.active = active
        if sync == nil { sync = WatchSync(model: self) }
        polling?.cancel(); polling = nil
        guard active, isConfigured else { return }
        if !ChargerSource.isDemo {
            EnergyLedger.shared.pullFromCloud()
            if let synced = AppConfig.lastStrategy {
                currentStrategy = synced
            }
        }
        polling = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refresh()
                do { try await Task.sleep(for: .seconds(5)) } catch { break }
            }
        }
    }

    func refresh() async {
        guard isConfigured, fetchTask == nil, busyPorts.isEmpty else { return }
        let epoch = generation
        let task = Task { try await ChargerSource.fetch() }
        fetchTask = task
        defer { fetchTask = nil }
        do {
            let fresh = try await task.value
            guard generation == epoch, !Task.isCancelled, busyPorts.isEmpty else { return }
            snapshot = fresh
            energySummary = ChargerSource.currentEnergySummary(weeks: 4)
            if let synced = AppConfig.lastStrategy {
                currentStrategy = synced
            }
            isOnline = true
            errorMessage = nil
        } catch {
            guard generation == epoch, !Task.isCancelled else { return }
            isOnline = false
        }
    }

    func applyConfiguration(
        url: URL?,
        demo: Bool,
        nickname: String?,
        iCloudSync: Bool? = nil,
        strategy: ChargingStrategy? = nil,
        strategyAt: TimeInterval? = nil
    ) async {
        if let iCloudSync {
            AppConfig.iCloudEnergySyncEnabled = iCloudSync
        }
        let normalizedNickname = nickname.flatMap { $0.isEmpty ? nil : $0 }
        let configChanged = AppConfig.serverURL != url
            || ChargerSource.isDemo != demo
            || AppConfig.customDeviceName != normalizedNickname

        if configChanged {
            generation += 1
            let epoch = generation
            polling?.cancel(); polling = nil
            _ = try? await fetchTask?.value
            _ = try? await controlTask?.value
            guard generation == epoch else { return }
            if AppConfig.serverURL != url || ChargerSource.isDemo != demo { AppConfig.resetDeviceData() }
            AppConfig.setServerURL(url)
            ChargerSource.isDemo = demo
            AppConfig.customDeviceName = normalizedNickname
            snapshot = SnapshotStore.load(); isConfigured = ChargerSource.isConfigured; isOnline = false
        }

        if !demo {
            if let strategy, let strategyAt {
                AppConfig.adoptStrategyIfNewer(strategy, at: strategyAt)
            }
            if iCloudSync == true || AppConfig.iCloudEnergySyncEnabled {
                EnergyLedger.shared.pullFromCloud()
            }
            if let synced = AppConfig.lastStrategy {
                currentStrategy = synced
            }
        }

        if configChanged {
            setActive(active)
            await refresh()
        }
    }

    func startDemo() async {
        await applyConfiguration(url: nil, demo: true, nickname: nil)
        WidgetCenter.shared.reloadAllTimelines()
    }

    func setPort(_ index: Int, on: Bool) async {
        guard busyPorts.isEmpty else { return }
        busyPorts.insert(index)
        let epoch = generation
        defer { busyPorts.remove(index); controlTask = nil; WidgetCenter.shared.reloadAllTimelines() }
        do {
            let read = fetchTask
            let task = Task {
                _ = try? await read?.value
                try await ChargerSource.setPort(index, on: on)
            }
            controlTask = task
            try await task.value
            guard generation == epoch else { return }
            snapshot = SnapshotStore.load(); errorMessage = nil
        } catch {
            guard generation == epoch else { return }
            errorMessage = String(localized: "Couldn't update the port. Try again.")
        }
    }

    func setStrategy(_ strategy: ChargingStrategy) async {
        guard !isSwitchingStrategy else { return }
        if isPreviewDemo {
            currentStrategy = strategy
            return
        }
        isSwitchingStrategy = true
        let epoch = generation
        defer { isSwitchingStrategy = false; WidgetCenter.shared.reloadAllTimelines() }
        do {
            try await ChargerSource.setStrategy(strategy)
            guard generation == epoch else { return }
            currentStrategy = strategy
            if !ChargerSource.isDemo {
                sync?.pushStrategy(strategy, at: AppConfig.lastStrategyAt)
            }
            errorMessage = nil
        } catch {
            guard generation == epoch else { return }
            errorMessage = String(localized: "Couldn't switch charging mode. Try again.")
        }
    }
}
