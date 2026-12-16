import AppKit
import IOKit.ps
import KangChargeCore
import SwiftUI

private actor PowerSampler {
    func read() throws -> MacPowerReading {
        try Task.checkCancellation()
        return MacPowerReader.read()
    }
}

@MainActor @Observable
final class MacPowerMonitor: NSObject {
    private(set) var reading: MacPowerReading?
    private(set) var stale = false
    @ObservationIgnored var onChange: (() -> Void)?
    private let sampler = PowerSampler()
    private var loop: Task<Void, Never>?
    private var source: CFRunLoopSource?
    private var sleeping = false
    private var displayAsleep = false
    private var freshness = MacPowerFreshness()
    private var started = false

    var windowVisible = false { didSet { if oldValue != windowVisible { reschedule() } } }
    var panelVisible = false { didSet { if oldValue != panelVisible { reschedule() } } }
    var capsuleVisible = false { didSet { if oldValue != capsuleVisible { reschedule() } } }

    func start() {
        guard !started, !ChargerStore.isRunningInPreview else { return }
        started = true
        let center = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
                     NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification] {
            center.addObserver(self, selector: #selector(powerEvent), name: name, object: nil)
        }
        source = IOPSNotificationCreateRunLoopSource({ _ in
            NotificationCenter.default.post(name: .macSourceChanged, object: nil)
        }, nil)?.takeRetainedValue()
        if let source { CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes) }
        NotificationCenter.default.addObserver(self, selector: #selector(powerEvent), name: .macSourceChanged, object: nil)
        reschedule()
    }

    func stop() {
        started = false
        loop?.cancel()
        loop = nil
        if let source { CFRunLoopSourceInvalidate(source) }
        source = nil
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func powerEvent(_ note: Notification) {
        switch note.name {
        case NSWorkspace.willSleepNotification: sleeping = true
        case NSWorkspace.didWakeNotification: sleeping = false
        case NSWorkspace.screensDidSleepNotification: displayAsleep = true
        case NSWorkspace.screensDidWakeNotification: displayAsleep = false
        default: break
        }
        if sleeping || displayAsleep {
            reading = nil
            freshness = MacPowerFreshness()
            stale = false
            onChange?()
        }
        reschedule()
    }

    private func reschedule() {
        loop?.cancel()
        loop = nil
        let detail = windowVisible || panelVisible
        guard started, !sleeping, !displayAsleep, detail || capsuleVisible else {
            reading = nil
            freshness = MacPowerFreshness()
            stale = false
            return
        }
        loop = Task { [weak self, sampler] in
            var failed = false
            do {
                // Collapse bursts from power notifications and simultaneous view changes.
                try await Task.sleep(for: .milliseconds(120))
                while !Task.isCancelled {
                    let next = try await sampler.read()
                    try Task.checkCancellation()
                    self?.accept(next)
                    // Retry once after a transition, then back off on unsupported hardware.
                    let seconds = next.snapshot.hasPower ? (detail ? 5 : 15) : (failed ? 30 : 2)
                    failed = !next.snapshot.hasPower
                    try await Task.sleep(for: .seconds(seconds), tolerance: .seconds(seconds / 5))
                }
            } catch is CancellationError {
                return
            } catch {
                assertionFailure("Unexpected sampler error")
            }
        }
    }

    func accept(_ next: MacPowerReading) {
        stale = freshness.isStale(next.snapshot, count: next.count, at: next.readAt)
        reading = stale ? nil : next
        onChange?()
    }
}

private extension Notification.Name {
    static let macSourceChanged = Self("SugarWatt.PowerSourceChanged")
}

struct PowerWindowObserver: NSViewRepresentable {
    let monitor: MacPowerMonitor

    func makeNSView(context: Context) -> ViewProbe { ViewProbe(monitor: monitor) }
    func updateNSView(_ nsView: ViewProbe, context: Context) {}

    final class ViewProbe: NSView {
        private weak var monitor: MacPowerMonitor?

        init(monitor: MacPowerMonitor) {
            self.monitor = monitor
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            NotificationCenter.default.removeObserver(self)
            if let window {
                NotificationCenter.default.addObserver(self, selector: #selector(syncVisibility),
                                                        name: NSWindow.didChangeOcclusionStateNotification, object: window)
            }
            syncVisibility()
        }

        @objc private func syncVisibility() {
            monitor?.windowVisible = window?.occlusionState.contains(.visible) == true
        }
    }
}
