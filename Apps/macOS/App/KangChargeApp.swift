import SwiftUI
import TipKit
import KangChargeCore
import KangChargeUI

@main
struct KangChargeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.openWindow) private var openWindow
    private var store: ChargerStore { appDelegate.store }

    private func installWindowAction(_ action: OpenWindowAction) {
        appDelegate.openMainWindow = { action(id: "main") }
    }

    var body: some Scene {
        let _ = installWindowAction(openWindow)
        Window("SugarWatt", id: "main") {
            MainRootView()
                .environment(StatusBarController.shared.power)
                .background(PowerWindowObserver(monitor: StatusBarController.shared.power))
                .environmentObject(store)
                .environmentObject(AppVisibility.shared)
                .environmentObject(UpdateChecker.shared)
                .frame(minWidth: 860, minHeight: 600)
        }
        .defaultSize(width: 1020, height: 700)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(after: .toolbar) {
                Button(String(localized: "Refresh")) {
                    Task { await store.refreshAll() }
                }
                .keyboardShortcut("r")
            }
        }

        Settings {
            SettingsView()
                .environmentObject(store)
                .environmentObject(AppVisibility.shared)
                .environmentObject(UpdateChecker.shared)
        }
    }
}


struct MainRootView: View {
    @EnvironmentObject private var store: ChargerStore
    @EnvironmentObject private var visibility: AppVisibility
    @EnvironmentObject private var updater: UpdateChecker
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Group {
            if store.isConfigured {
                DashboardView()
            } else {
                SetupView()
            }
        }
        .onAppear {
            guard !ChargerStore.isRunningInPreview else { return }
            BackgroundNoticeController.shared.dismiss()
            try? Tips.configure()
            visibility.applyActivationPolicy()
            FloatingPillController.shared.attach(store: store) {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main")
            }
            #if !APP_STORE
            updater.checkOnLaunchIfNeeded()
            #endif
            #if DEBUG
            DebugSnapshot.runIfRequested(store: store)
            #endif
        }
        .onDisappear {
            // The window closed but the app keeps recording: say so the first time.
            BackgroundNoticeController.shared.mainWindowDidClose()
        }
        .onReceive(NotificationCenter.default.publisher(for: AppVisibility.reopenMainWindowNotification)) { _ in
            openWindow(id: "main")
            NSApp.activate(ignoringOtherApps: true)
        }
    }
}
