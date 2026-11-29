import SwiftUI
import KangChargeCore
import KangChargeUI

private enum SplitDockVariant: String, CaseIterable, Identifiable {
    case pairedCapsule = "Option A · Paired Capsule"
    case twinOrbs = "Option B · Twin Orbs"
    case edgeAnchored = "Option C · Corner Split"

    var id: String { rawValue }
}

/// Full-window contextual preview showing the clean top-right titlebar + live A/B/C split dock at the bottom.
private struct SplitDockFullWindowPreview: View {
    @StateObject private var store = ChargerStore(previewDemo: true)
    @State private var variant: SplitDockVariant = .pairedCapsule
    @State private var isRefreshing = false
    @State private var statusBanner: String?

    var body: some View {
        ZStack(alignment: .bottom) {
            OverviewCanvas(onSelectPort: { _ in })
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(KCStyle.canvasBackground(for: .dark))

            LinearGradient(
                colors: [
                    KCStyle.canvasBackground(for: .dark).opacity(0),
                    KCStyle.canvasBackground(for: .dark).opacity(0.88),
                    KCStyle.canvasBackground(for: .dark)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: 86)
            .allowsHitTesting(false)

            VStack(spacing: 10) {
                if let statusBanner {
                    Text(statusBanner)
                        .font(.caption.weight(.medium))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(.regularMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                switch variant {
                case .pairedCapsule:
                    HStack(spacing: 10) {
                        FloatingControlBar()
                        PreviewUtilityDock(
                            style: .pairedCapsule,
                            isRefreshing: isRefreshing,
                            onRefresh: { flash("Refreshed telemetry (⌘R)") },
                            onSettings: { flash("Opened Settings (⌘,)") }
                        )
                    }
                case .twinOrbs:
                    HStack(spacing: 10) {
                        FloatingControlBar()
                        PreviewUtilityDock(
                            style: .twinOrbs,
                            isRefreshing: isRefreshing,
                            onRefresh: { flash("Refreshed telemetry (⌘R)") },
                            onSettings: { flash("Opened Settings (⌘,)") }
                        )
                    }
                case .edgeAnchored:
                    ZStack {
                        FloatingControlBar()
                        HStack {
                            Spacer()
                            PreviewUtilityDock(
                                style: .pairedCapsule,
                                isRefreshing: isRefreshing,
                                onRefresh: { flash("Refreshed telemetry (⌘R)") },
                                onSettings: { flash("Opened Settings (⌘,)") }
                            )
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 16)
            .padding(.horizontal, 22)
        }
        .overlay(alignment: .topTrailing) {
            Picker("Layout", selection: $variant) {
                ForEach(SplitDockVariant.allCases) { item in
                    Text(item.rawValue).tag(item)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 470)
            .padding(14)
        }
        .frame(width: 980, height: 680)
        .environmentObject(store)
        .environmentObject(UpdateChecker.shared)
        .preferredColorScheme(.dark)
    }

    private func flash(_ text: String) {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.85)) {
            statusBanner = text
        }
        Task {
            try? await Task.sleep(for: .seconds(1.5))
            withAnimation { statusBanner = nil }
        }
    }
}

#Preview("Split Dock · Full Canvas") {
    SplitDockFullWindowPreview()
}
