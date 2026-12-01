import Foundation
import Security
import SwiftUI
import KangChargeCore

/// Lightweight, zero-dependency release checker against GitHub Releases.
/// macOS and iOS share one repo, so only `macos-v<version>` releases count, and
/// pre-releases (TestFlight betas) are ignored.
/// Runs silently at most once per 24 hours on launch, fails silently when offline,
/// and never interrupts active work.
@MainActor
final class UpdateChecker: ObservableObject {
    static let shared = UpdateChecker()

    enum Status: Equatable {
        case idle
        case checking
        case upToDate
        case available(version: String, url: URL, notes: String?)
        case failed
    }

    private enum Key {
        static let autoCheck = "kc.autoCheckUpdates"
        static let lastChecked = "kc.lastUpdateCheck"
    }

    private var releasesAPI: URL { AppMetadataStore.current.releasesAPIURL }
    private var fallbackReleasesPage: URL { AppMetadataStore.current.releasesURL }

    @Published var autoCheckEnabled: Bool {
        didSet { UserDefaults.standard.set(autoCheckEnabled, forKey: Key.autoCheck) }
    }
    @Published var status: Status = .idle

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "2.0.0"
    }

    private init() {
        let defaults = UserDefaults.standard
        self.autoCheckEnabled = defaults.object(forKey: Key.autoCheck) as? Bool ?? true
    }

    /// True when Apple signed this binary for the Mac App Store or TestFlight.
    /// Backs up the `APP_STORE` compile flag: a store build must never ship its own updater,
    /// even if it was archived locally without the flag.
    static let isAppStoreSigned: Bool = {
        var code: SecCode?
        var requirement: SecRequirement?
        // Leaf certificate OID 1.2.840.113635.100.6.1.9 marks Apple's Mac App Store signing.
        let text = "anchor apple generic and certificate leaf[field.1.2.840.113635.100.6.1.9] exists" as CFString
        guard SecCodeCopySelf([], &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(text, [], &requirement) == errSecSuccess, let requirement else {
            return false
        }
        return SecCodeCheckValidity(code, [], requirement) == errSecSuccess
    }()

    func checkOnLaunchIfNeeded() {
        guard autoCheckEnabled, !Self.isAppStoreSigned else { return }
        if let last = UserDefaults.standard.object(forKey: Key.lastChecked) as? Date,
           Date().timeIntervalSince(last) < 24 * 3600 {
            return
        }
        Task { await checkNow(silent: true) }
    }

    func checkNow(silent: Bool = false) async {
        guard !Self.isAppStoreSigned else { return }
        if !silent { status = .checking }
        var request = URLRequest(url: releasesAPI)
        request.timeoutInterval = 10
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("SugarWatt/\(currentVersion)", forHTTPHeaderField: "User-Agent")

        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCache = nil
        let session = URLSession(configuration: config)

        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                if !silent { status = .upToDate }
                return
            }
            struct Release: Decodable {
                let tagName: String
                let htmlUrl: String
                let body: String?
                let draft: Bool?
                let prerelease: Bool?
            }
            let releases = try JSONDecoder.snakeCase.decode([Release].self, from: data)
            UserDefaults.standard.set(Date(), forKey: Key.lastChecked)

            let candidates = releases.compactMap { release -> (version: String, release: Release)? in
                guard release.draft != true, release.prerelease != true,
                      let version = Self.macVersion(fromTag: release.tagName) else { return nil }
                return (version, release)
            }
            guard let newest = candidates.max(by: { Self.isNewer($1.version, than: $0.version) }) else {
                if !silent { status = .upToDate }
                return
            }
            let remote = newest.version
            let release = newest.release
            if Self.isNewer(remote, than: currentVersion) {
                let url = URL(string: release.htmlUrl) ?? fallbackReleasesPage
                status = .available(version: remote, url: url, notes: release.body)
            } else if !silent {
                status = .upToDate
            }
        } catch {
            if !silent { status = .failed }
        }
    }

    /// "macos-v2.2.0" → "2.2.0"; other platforms' tags → nil.
    static func macVersion(fromTag tag: String) -> String? {
        let prefix = "macos-v"
        guard tag.lowercased().hasPrefix(prefix) else { return nil }
        let version = String(tag.dropFirst(prefix.count))
        return version.split(separator: ".").allSatisfy({ Int($0) != nil }) ? version : nil
    }

    static func isNewer(_ remote: String, than local: String) -> Bool {
        let r = remote.split(separator: ".").compactMap { Int($0) }
        let l = local.split(separator: ".").compactMap { Int($0) }
        let count = max(r.count, l.count)
        for i in 0..<count {
            let rv = i < r.count ? r[i] : 0
            let lv = i < l.count ? l[i] : 0
            if rv != lv { return rv > lv }
        }
        return false
    }
}
