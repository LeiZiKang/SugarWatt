import SwiftUI

/// Platform-neutral connection state for `StatusDot`.
public enum KCConnectionState: Equatable, Sendable {
    case connecting
    case online
    case offline(String)
}

/// Tiny colored connection indicator with a hover help label.
public struct StatusDot: View {
    public var state: KCConnectionState
    public var size: CGFloat

    public init(state: KCConnectionState, size: CGFloat = 7) {
        self.state = state
        self.size = size
    }

    private var color: Color {
        switch state {
        case .online: return KCStyle.charging
        case .connecting: return KCStyle.caution
        case .offline: return .secondary
        }
    }

    private var label: String {
        switch state {
        case .online: return String(localized: "Live via MCP", bundle: .module)
        case .connecting: return String(localized: "Connecting…", bundle: .module)
        case .offline(let msg): return msg
        }
    }

    public var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .help(label)
    }
}

/// Floating capsule toast for success / error feedback.
public struct ToastPill: View {
    public var message: String
    public var isError: Bool

    public init(message: String, isError: Bool) {
        self.message = message
        self.isError = isError
    }

    public var body: some View {
        HStack(spacing: 8) {
            Image(systemName: isError ? "exclamationmark.circle.fill" : "checkmark.circle.fill")
                .foregroundStyle(isError ? KCStyle.hot : KCStyle.charging)
            Text(message)
                .font(.callout.weight(.medium))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Color.primary.opacity(0.10), lineWidth: 0.75))
        .shadow(color: .black.opacity(0.10), radius: 10, y: 3)
    }
}

/// Inline "new version available" banner with a download link.
public struct UpdateBanner: View {
    public let version: String
    public let url: URL

    public init(version: String, url: URL) {
        self.version = version
        self.url = url
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.down.circle.fill")
                .foregroundStyle(KCStyle.accent)
            Text(String(localized: "SugarWatt \(version) is available.", bundle: .module))
                .font(.callout.weight(.medium))
            Spacer()
            Link(String(localized: "Download", bundle: .module), destination: url)
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(KCStyle.accent.opacity(0.08)))
    }
}

#Preview("Feedback · StatusDot / Toast / Update") {
    VStack(alignment: .leading, spacing: 18) {
        HStack(spacing: 14) {
            StatusDot(state: .online)
            StatusDot(state: .connecting)
            StatusDot(state: .offline("Offline"))
        }
        ToastPill(message: "Port C1 turned off", isError: false)
        ToastPill(message: "Charger unreachable", isError: true)
        UpdateBanner(version: "2.2.2", url: URL(string: "https://leizikang.github.io/SugarWatt/")!)
            .frame(width: 420)
    }
    .padding(24)
}
