import SwiftUI
import AppKit
import KangChargeCore
import KangChargeUI

// MARK: - Floating power pill ("hover over the screen")

/// Small always-on-top capsule near the top of the screen with the live wattage and the
/// current charging mode. Click opens the main window; drag moves it (position is remembered);
/// right-click offers Hide. Off by default (Settings → General → App Presence).
struct FloatingPillView: View {
    @EnvironmentObject private var store: ChargerStore

    private var isOnline: Bool { store.connection == .online }

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(isOnline ? Color.green : Color.secondary)
                .frame(width: 7, height: 7)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(store.isConfigured ? KCFormat.watts(store.totalPower) : "—")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("W")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            if let mode = store.lastStrategy {
                Rectangle()
                    .fill(Color.primary.opacity(0.15))
                    .frame(width: 1, height: 14)
                HStack(spacing: 4) {
                    Image(systemName: mode.symbol)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(mode.accentColor)
                    Text(mode.shortName)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75))
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { size in
            FloatingPillController.shared.contentSizeChanged(size)
        }
        .animation(.snappy(duration: 0.25), value: store.totalPower)
        .help(String(localized: "Click to open SugarWatt · drag to move"))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// Hosting view that tells a click (open the app) from a drag (move the panel).
private final class PillHostingView<Content: View>: NSHostingView<Content> {
    var onClick: (() -> Void)?
    var onHide: (() -> Void)?
    private var downLocation: NSPoint?

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func mouseDown(with event: NSEvent) {
        downLocation = event.locationInWindow
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start = downLocation else { return }
        let moved = hypot(event.locationInWindow.x - start.x, event.locationInWindow.y - start.y)
        if moved > 3 {
            downLocation = nil
            window?.performDrag(with: event)
        }
    }

    override func mouseUp(with event: NSEvent) {
        if downLocation != nil { onClick?() }
        downLocation = nil
    }

    override func menu(for event: NSEvent) -> NSMenu? {
        let menu = NSMenu()
        let open = NSMenuItem(title: String(localized: "Open SugarWatt"), action: #selector(openFromMenu), keyEquivalent: "")
        open.target = self
        let hide = NSMenuItem(title: String(localized: "Hide Floating Pill"), action: #selector(hideFromMenu), keyEquivalent: "")
        hide.target = self
        menu.items = [open, .separator(), hide]
        return menu
    }

    @objc private func openFromMenu() { onClick?() }
    @objc private func hideFromMenu() { onHide?() }
}

@MainActor
final class FloatingPillController {
    static let shared = FloatingPillController()

    private var panel: NSPanel?
    private weak var store: ChargerStore?
    private var onOpenMainWindow: (() -> Void)?

    func attach(store: ChargerStore, onOpenMainWindow: @escaping () -> Void) {
        guard !ChargerStore.isRunningInPreview else { return }
        self.store = store
        self.onOpenMainWindow = onOpenMainWindow
        setVisible(AppVisibility.shared.showFloatingPill)
    }

    func setVisible(_ visible: Bool) {
        guard !ChargerStore.isRunningInPreview else { return }
        if visible {
            guard let store else { return } // shown once the main view attaches
            if panel == nil { panel = makePanel(store: store) }
            panel?.orderFrontRegardless()
        } else {
            panel?.orderOut(nil)
            panel = nil
        }
    }

    /// Keep the panel hugging the capsule, anchored at its top center, as the text width changes.
    func contentSizeChanged(_ size: CGSize) {
        guard let panel, size.width > 0, size.height > 0 else { return }
        let old = panel.frame
        guard abs(old.width - size.width) > 0.5 || abs(old.height - size.height) > 0.5 else { return }
        panel.setFrame(NSRect(x: old.midX - size.width / 2, y: old.maxY - size.height,
                              width: size.width, height: size.height), display: true)
    }

    private func makePanel(store: ChargerStore) -> NSPanel {
        let panel = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 34),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false

        let hosting = PillHostingView(rootView: FloatingPillView().environmentObject(store).tint(KCStyle.accent))
        hosting.onClick = { [weak self] in self?.onOpenMainWindow?() }
        hosting.onHide = { AppVisibility.shared.showFloatingPill = false }
        panel.contentView = hosting

        // Default: centered just below the menu bar; afterwards the user's drag position wins.
        if !panel.setFrameUsingName(Self.autosaveName), let screen = NSScreen.main {
            let size = hosting.fittingSize
            let frame = screen.visibleFrame
            panel.setFrame(NSRect(x: frame.midX - size.width / 2, y: frame.maxY - size.height - 10,
                                  width: size.width, height: size.height), display: false)
        }
        panel.setFrameAutosaveName(Self.autosaveName)
        return panel
    }

    private static let autosaveName = "SugarWattFloatingPill"
}

#Preview("Floating Pill · Light") {
    FloatingPillView()
        .environmentObject(ChargerStore(previewDemo: true))
        .padding(30)
        .background(Color.gray.opacity(0.25))
}

#Preview("Floating Pill · Dark") {
    FloatingPillView()
        .environmentObject(ChargerStore(previewDemo: true))
        .padding(30)
        .background(Color.black.opacity(0.6))
        .preferredColorScheme(.dark)
}
