import SwiftUI
import AppKit
import KangChargeCore
import KangChargeUI

// MARK: - First-close notice ("still recording in the background")

/// Shown once, the first time the main window closes: tells the user SugarWatt is still
/// recording, where to find it, that recording pauses while the Mac sleeps, and how to quit.
struct BackgroundNoticeView: View {
    enum Home { case menuBar, dock }

    let home: Home
    var onDismiss: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "record.circle")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(KCStyle.accent)
                    .symbolEffect(.pulse, options: .repeating)
                Text(String(localized: "SugarWatt keeps recording"))
                    .font(.system(size: 13, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 6) {
                row(home == .menuBar ? "menubar.arrow.up.rectangle" : "dock.rectangle",
                    home == .menuBar
                        ? String(localized: "Still running in the menu bar")
                        : String(localized: "Still running in the Dock"))
                row("moon.zzz", String(localized: "Pauses while your Mac sleeps, resumes on wake"))
                row("command", String(localized: "Press ⌘Q to quit completely"))
            }

            HStack {
                Spacer()
                Button(String(localized: "Got it"), action: onDismiss)
                    .controlSize(.small)
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(14)
        .frame(width: 300, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
        )
        .fixedSize()
        .accessibilityElement(children: .contain)
    }

    private func row(_ symbol: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .frame(width: 16)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.primary.opacity(0.85))
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Hosting view that takes the first click, so "Got it" works without activating the app.
private final class NoticeHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

@MainActor
final class BackgroundNoticeController {
    static let shared = BackgroundNoticeController()

    private static let shownKey = "kc.didShowBackgroundNotice"
    private static let visibleSeconds: Double = 9

    private var panel: NSPanel?
    private var hideTask: Task<Void, Never>?

    /// Set while the app quits so closing windows on ⌘Q does not show the notice.
    var isTerminating = false

    /// Call when the main window closes. Shows the notice only the first time.
    func mainWindowDidClose() {
        guard !ChargerStore.isRunningInPreview, !isTerminating,
              !UserDefaults.standard.bool(forKey: Self.shownKey) else { return }
        UserDefaults.standard.set(true, forKey: Self.shownKey)
        show()
    }

    private func show() {
        let anchor = StatusBarController.shared.buttonFrameOnScreen
        let home: BackgroundNoticeView.Home = anchor != nil ? .menuBar : .dock
        let hosting = NoticeHostingView(rootView: BackgroundNoticeView(home: home) { [weak self] in
            self?.dismiss()
        }.tint(KCStyle.accent))
        let size = hosting.fittingSize

        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = hosting

        // Under the menu bar icon when there is one; otherwise top center of the main screen.
        let origin: NSPoint
        if let anchor, let screen = NSScreen.screens.first(where: { $0.frame.intersects(anchor) }) {
            let visible = screen.visibleFrame
            let x = min(max(anchor.midX - size.width / 2, visible.minX + 8), visible.maxX - size.width - 8)
            origin = NSPoint(x: x, y: anchor.minY - size.height - 6)
        } else {
            let visible = (Self.debugScreen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
            origin = NSPoint(x: visible.midX - size.width / 2, y: visible.maxY - size.height - 10)
        }
        panel.setFrameOrigin(origin)

        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.25; panel.animator().alphaValue = 1 }
        self.panel = panel

        hideTask?.cancel()
        hideTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(Self.visibleSeconds * 1_000_000_000))
            guard !Task.isCancelled else { return }
            self?.dismiss()
        }
    }

    /// Debug self-tests can pick the display: `-kcNoticeScreen "<display name>"`.
    private static var debugScreen: NSScreen? {
        #if DEBUG
        guard let name = UserDefaults.standard.string(forKey: "kcNoticeScreen") else { return nil }
        return NSScreen.screens.first { $0.localizedName == name }
        #else
        return nil
        #endif
    }

    func dismiss() {
        hideTask?.cancel()
        hideTask = nil
        guard let panel else { return }
        self.panel = nil
        NSAnimationContext.runAnimationGroup({ $0.duration = 0.25; panel.animator().alphaValue = 0 }) {
            panel.orderOut(nil)
        }
    }
}

#Preview("Background Notice · Menu Bar") {
    BackgroundNoticeView(home: .menuBar)
        .tint(KCStyle.accent)
        .padding(30)
        .background(Color.gray.opacity(0.25))
}

#Preview("Background Notice · Dock (menu bar icon hidden)") {
    BackgroundNoticeView(home: .dock)
        .tint(KCStyle.accent)
        .padding(30)
        .background(Color.gray.opacity(0.25))
}

#Preview("Background Notice · Dark") {
    BackgroundNoticeView(home: .menuBar)
        .tint(KCStyle.accent)
        .padding(30)
        .background(Color.black.opacity(0.6))
        .preferredColorScheme(.dark)
}
