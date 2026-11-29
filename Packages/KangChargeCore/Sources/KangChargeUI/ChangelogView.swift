import SwiftUI
import KangChargeCore

/// Shared, bilingual in-app What's New / Changelog screen for both iOS and macOS Settings.
public struct ChangelogView: View {
    public let platform: AppPlatform
    @State private var releases: [AppChangelogRelease]
    private var zh: Bool { Locale.kcPrefersChinese }

    public init(platform: AppPlatform) {
        self.platform = platform
        _releases = State(initialValue: AppMetadataStore.changelog(for: platform))
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(releases) { release in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(release.formattedVersion)
                                .font(.caption.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(KCStyle.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(KCStyle.accent.opacity(0.14)))

                            HStack(spacing: 4) {
                                ForEach(release.platforms, id: \.self) { p in
                                    Text(p.displayName)
                                        .font(.caption2.weight(.medium))
                                        .foregroundStyle(.secondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Capsule().fill(Color.primary.opacity(0.06)))
                                }
                            }

                            Spacer()

                            Text(release.date)
                                .font(.caption2)
                                .monospacedDigit()
                                .foregroundStyle(.tertiary)
                        }

                        Text(release.localizedTitle)
                            .font(.headline)

                        VStack(alignment: .leading, spacing: 7) {
                            ForEach(release.localizedHighlights, id: \.self) { item in
                                HStack(alignment: .top, spacing: 8) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.caption)
                                        .foregroundStyle(KCStyle.charging)
                                        .padding(.top, 2)
                                    Text(item)
                                        .font(.callout)
                                        .foregroundStyle(.secondary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.primary.opacity(0.04))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.75)
                    )
                }

                HStack {
                    Spacer()
                    Link(destination: AppMetadataStore.current.releasesURL) {
                        Label(
                            zh ? "在 GitHub 查看完整发布历史" : "View full release history on GitHub",
                            systemImage: "arrow.up.right.square"
                        )
                        .font(.caption.weight(.medium))
                    }
                    Spacer()
                }
                .padding(.top, 4)
            }
            .padding(16)
        }
        .navigationTitle(zh ? "更新日志" : "What's New")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .task {
            if ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] != "1" {
                if await AppMetadataStore.refreshChangelogIfAvailable() {
                    releases = AppMetadataStore.changelog(for: platform)
                }
            }
        }
    }
}

#Preview("Changelog · iOS") {
    NavigationStack {
        ChangelogView(platform: .iOS)
    }
}

#Preview("Changelog · macOS") {
    ChangelogView(platform: .macOS)
        .frame(width: 480, height: 520)
}
