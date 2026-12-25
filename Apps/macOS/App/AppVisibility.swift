import SwiftUI
import AppKit
import Combine
import KangChargeCore
import KangChargeUI

/// Manages macOS Dock persistence and Menu Bar visibility using native AppKit
/// (`NSApplication.setActivationPolicy` + `NSStatusItem` + `NSPopover`).
/// Avoids SwiftUI's `MenuBarExtra(isInserted:)` menu-bar graph invalidation loop on macOS 27.
@MainActor
final class AppVisibility: ObservableObject {
    static let shared = AppVisibility()
    static let reopenMainWindowNotification = Notification.Name("KangCharge.ReopenMainWindow")

    enum MenuDisplay: String { case mac, charger }

    @Published var menuDisplay: MenuDisplay {
        didSet {
            UserDefaults.standard.set(menuDisplay.rawValue, forKey: Key.menuDisplay)
            StatusBarController.shared.refreshDisplay()
        }
    }

    private enum Key {
        static let menuDisplay = "kc.menuDisplay"
        static let showInDock = "kc.showInDock"
        static let showInMenuBar = "kc.showInMenuBar"
        static let showFloatingPill = "kc.showFloatingPill"
    }

    @Published var showInDock: Bool {
        didSet {
            guard showInDock != oldValue else { return }
            if !showInDock && !showInMenuBar {
                showInMenuBar = true
            }
            UserDefaults.standard.set(showInDock, forKey: Key.showInDock)
            applyActivationPolicy()
        }
    }

    @Published var showInMenuBar: Bool {
        didSet {
            guard showInMenuBar != oldValue else { return }
            if !showInMenuBar && !showInDock {
                showInDock = true
            }
            UserDefaults.standard.set(showInMenuBar, forKey: Key.showInMenuBar)
            StatusBarController.shared.setVisible(showInMenuBar)
        }
    }

    /// Always-on-top wattage + mode capsule near the top of the screen. Off by default.
    @Published var showFloatingPill: Bool {
        didSet {
            guard showFloatingPill != oldValue else { return }
            UserDefaults.standard.set(showFloatingPill, forKey: Key.showFloatingPill)
            FloatingPillController.shared.setVisible(showFloatingPill)
        }
    }

    private init() {
        let defaults = UserDefaults.standard
        menuDisplay = defaults.string(forKey: Key.menuDisplay).flatMap(MenuDisplay.init) ?? .mac
        self.showFloatingPill = defaults.bool(forKey: Key.showFloatingPill)
        let dock = defaults.object(forKey: Key.showInDock) as? Bool ?? true
        let menuBar = defaults.object(forKey: Key.showInMenuBar) as? Bool ?? true
        self.showInDock = dock || !menuBar
        self.showInMenuBar = menuBar
    }

    func applyActivationPolicy() {
        guard !ChargerStore.isRunningInPreview else { return }
        let target: NSApplication.ActivationPolicy = showInDock ? .regular : .accessory
        if NSApp?.activationPolicy() != target {
            NSApp?.setActivationPolicy(target)
        }
        if showInDock {
            NSApp?.activate(ignoringOtherApps: true)
        }
    }
}

/// Native NSStatusItem + NSPopover controller for reliable live wattage display and instant show/hide toggling.
@MainActor
final class StatusBarController: NSObject, NSPopoverDelegate {
    static let shared = StatusBarController()

    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var cancellables: Set<AnyCancellable> = []
    private weak var store: ChargerStore?
    private var onOpenMainWindow: (() -> Void)?
    private var lastPill: MacPowerPill?
    let power = MacPowerMonitor()

    var isPopoverShown: Bool { popover?.isShown == true }

    func attach(store: ChargerStore, onOpenMainWindow: @escaping () -> Void) {
        guard !ChargerStore.isRunningInPreview, self.store == nil else { return }
        self.store = store
        self.onOpenMainWindow = onOpenMainWindow
        power.onChange = { [weak self] in self?.updateTitle() }
        power.start()

        let pop = NSPopover()
        pop.delegate = self
        pop.behavior = .transient
        pop.animates = true
        self.popover = pop

        setVisible(AppVisibility.shared.showInMenuBar)

        store.$snapshot
            .combineLatest(store.$isConfigured)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _, _ in
                if AppVisibility.shared.menuDisplay == .charger { self?.updateTitle() }
            }
            .store(in: &cancellables)
    }

    /// Screen frame of the menu bar icon, or nil when it is hidden.
    var buttonFrameOnScreen: NSRect? {
        guard let button = statusItem?.button, let window = button.window else { return nil }
        return window.convertToScreen(button.convert(button.bounds, to: nil))
    }

    func setVisible(_ visible: Bool) {
        guard !ChargerStore.isRunningInPreview else { return }
        if visible {
            if statusItem == nil {
                let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
                item.autosaveName = "SugarWatt.MainStatusItem"
                if let button = item.button {
                    button.font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
                    button.target = self
                    button.action = #selector(togglePopover(_:))
                }
                statusItem = item
            }
            statusItem?.isVisible = true
        } else {
            popover?.performClose(nil)
            if let item = statusItem {
                NSStatusBar.system.removeStatusItem(item)
                statusItem = nil
            }
        }
        refreshDisplay()
    }

    func refreshDisplay() {
        lastPill = nil
        power.capsuleVisible = statusItem != nil && AppVisibility.shared.menuDisplay == .mac
        updateTitle()
    }

    private func updateTitle() {
        guard let button = statusItem?.button, let store else { return }
        if AppVisibility.shared.menuDisplay == .mac {
            let pill = MacPowerPill(power.reading?.snapshot ?? .init())
            guard pill != lastPill else { return }
            lastPill = pill
            button.title = ""
            button.imagePosition = .imageOnly
            button.image = pill.image(height: min(22, NSStatusBar.system.thickness))
            button.toolTip = pill.description
            button.setAccessibilityLabel(pill.description)
            return
        }
        button.imagePosition = .imageLeading
        button.toolTip = String(localized: "Desk Charger Wattage")
        button.setAccessibilityLabel(button.toolTip)
        if store.isConfigured {
            button.image = NSImage(systemSymbolName: "bolt.fill", accessibilityDescription: "SugarWatt")
            button.title = " \(KCFormat.watts(store.totalPower))W"
        } else {
            button.image = NSImage(systemSymbolName: "bolt.slash", accessibilityDescription: "SugarWatt")
            button.title = ""
        }
    }

    func popoverWillShow(_ notification: Notification) { power.panelVisible = true }
    func popoverDidClose(_ notification: Notification) {
        power.panelVisible = false
        popover?.contentViewController = nil
    }

    private func makePopoverContentController() -> NSViewController? {
        guard let store else { return nil }
        let openAction = onOpenMainWindow
        let rootView = MenuBarPanel(onOpenMainWindow: { [weak self] in
            self?.popover?.performClose(nil)
            openAction?()
        })
        .environment(power)
        .environmentObject(store)
        .environmentObject(AppVisibility.shared)
        .tint(KCStyle.accent)
        let host = NSHostingController(rootView: rootView)
        host.sizingOptions = [.preferredContentSize]
        return host
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem?.button, let popover else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            if popover.contentViewController == nil {
                popover.contentViewController = makePopoverContentController()
            }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let store = ChargerStore()
    var openMainWindow: (() -> Void)?

    func attachStatusItem() {
        guard !ChargerStore.isRunningInPreview else { return }
        StatusBarController.shared.attach(store: store) { [weak self] in
            NSApp.activate(ignoringOtherApps: true)
            self?.openMainWindow?()
        }
        store.start()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        attachStatusItem()
        // Closing the window must not let macOS reap the windowless app: it keeps polling
        // the charger and recording energy until the user quits explicitly (⌘Q / menu bar).
        ProcessInfo.processInfo.disableAutomaticTermination("Recording charger energy in the background")
        Task { @MainActor in
            AppVisibility.shared.applyActivationPolicy()
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "kcSnapshot") {
                NSApp.activate(ignoringOtherApps: true)
            }
            #endif
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        StatusBarController.shared.power.stop()
        BackgroundNoticeController.shared.isTerminating = true
        return .terminateNow
    }

    /// Stay resident in Dock and/or Menu Bar when the main window closes so live polling
    /// and the daily energy ledger keep updating cleanly in the background.
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    /// Reopen the main window when the user clicks the Dock icon.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            NotificationCenter.default.post(name: AppVisibility.reopenMainWindowNotification, object: nil)
        }
        return true
    }
}
