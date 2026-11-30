import SwiftUI

/// Stages of the entrance played when the phone turns sideways into the StandBy desk:
/// the screen goes black, a frosted glass with the "StandBy Mode" title rises out of it,
/// then the dashboard resolves underneath as the glass and title fade away.
public enum StandByCeremonyPhase: Equatable, Sendable {
    case idle
    case blackout
    case glass
    case reveal

    /// Runs the full sequence, reporting each stage through `apply` (called on the main actor
    /// inside `withAnimation`). Returns early if the surrounding task is cancelled.
    @MainActor
    public static func play(_ apply: @escaping @MainActor (StandByCeremonyPhase) -> Void) async {
        apply(.blackout)
        guard await pause(0.35) else { return }
        withAnimation(.easeOut(duration: 0.5)) { apply(.glass) }
        guard await pause(1.05) else { return }
        withAnimation(.easeInOut(duration: 0.65)) { apply(.reveal) }
        guard await pause(0.7) else { return }
        apply(.idle)
    }

    private static func pause(_ seconds: Double) async -> Bool {
        try? await Task.sleep(for: .seconds(seconds))
        return !Task.isCancelled
    }

    var contentBlur: CGFloat { self == .blackout || self == .glass ? 28 : 0 }
    var contentScale: CGFloat { self == .blackout || self == .glass ? 1.05 : 1 }
    var blackOpacity: Double { self == .blackout ? 1 : 0 }
    var glassOpacity: Double { self == .glass ? 1 : 0 }
    var titleOpacity: Double { self == .glass ? 1 : 0 }
    var titleScale: CGFloat {
        switch self {
        case .blackout: return 0.92
        case .glass: return 1
        case .reveal, .idle: return 1.06
        }
    }
}

/// Wraps the landscape desk dashboard and draws the entrance ceremony on top of it.
public struct StandByCeremony<Content: View>: View {
    private let phase: StandByCeremonyPhase
    private let content: Content

    public init(phase: StandByCeremonyPhase, @ViewBuilder content: () -> Content) {
        self.phase = phase
        self.content = content()
    }

    public var body: some View {
        ZStack {
            content
                .blur(radius: phase.contentBlur)
                .scaleEffect(phase.contentScale)

            if phase != .idle {
                ZStack {
                    Rectangle()
                        .fill(.ultraThinMaterial)
                        .overlay(Color.black.opacity(0.35))
                        .opacity(phase.glassOpacity)

                    Color.black.opacity(phase.blackOpacity)

                    VStack(spacing: 10) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 26, weight: .semibold))
                            .foregroundStyle(KCStyle.accent)
                        Text(String(localized: "StandBy Mode", bundle: .module))
                            .font(.system(size: 38, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .scaleEffect(phase.titleScale)
                    .opacity(phase.titleOpacity)
                }
                .environment(\.colorScheme, .dark)
                .ignoresSafeArea()
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
    }
}

// MARK: - Previews

private struct CeremonyPreviewDesk: View {
    var body: some View {
        ZStack {
            Color.black
            HStack(alignment: .firstTextBaseline, spacing: 28) {
                Text("21:48")
                    .font(.system(size: 96, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white)
                VStack(alignment: .leading, spacing: 4) {
                    Text("88 W")
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .foregroundStyle(KCStyle.accent)
                    Text("4 of 5 charging")
                        .font(.title3)
                        .foregroundStyle(.white.opacity(0.6))
                }
            }
        }
    }
}

private struct CeremonyReplayPreview: View {
    @State private var phase: StandByCeremonyPhase = .idle
    @State private var run: Task<Void, Never>?

    var body: some View {
        StandByCeremony(phase: phase) { CeremonyPreviewDesk() }
            .overlay(alignment: .bottomTrailing) {
                Button("Replay") {
                    run?.cancel()
                    run = Task { await StandByCeremonyPhase.play { phase = $0 } }
                }
                .buttonStyle(.borderedProminent)
                .tint(KCStyle.accent)
                .padding()
            }
            .frame(width: 844, height: 390)
            .task { await StandByCeremonyPhase.play { phase = $0 } }
    }
}

#Preview("StandBy Ceremony · Replay") {
    CeremonyReplayPreview()
}

#Preview("StandBy Ceremony · Stages") {
    VStack(spacing: 8) {
        ForEach([StandByCeremonyPhase.blackout, .glass, .reveal], id: \.self) { phase in
            StandByCeremony(phase: phase) { CeremonyPreviewDesk() }
                .frame(width: 422, height: 195)
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    .padding()
}
