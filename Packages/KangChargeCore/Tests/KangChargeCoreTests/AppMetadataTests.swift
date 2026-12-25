import XCTest
@testable import KangChargeCore

final class AppMetadataTests: XCTestCase {
    func testBundledJSONDecodesCleanlyWithCanonicalSugarWattURLs() {
        let config = AppMetadataStore.current
        XCTAssertEqual(config.appName, "SugarWatt")
        XCTAssertEqual(config.repositoryURL.absoluteString, "https://github.com/LeiZiKang/SugarWatt")
        XCTAssertEqual(config.releasesURL.absoluteString, "https://github.com/LeiZiKang/SugarWatt/releases")
        XCTAssertEqual(config.releasesAPIURL.absoluteString, "https://api.github.com/repos/LeiZiKang/SugarWatt/releases?per_page=30")
        XCTAssertEqual(config.websiteURL.absoluteString, "https://leizikang.github.io/SugarWatt/")
        XCTAssertEqual(AppMetadataStore.changelogFallbackURL.absoluteString, "https://leizikang.github.io/SugarWatt/api/changelog.json")
        XCTAssertEqual(EnergyEquivalentsCatalog.fallbackRemoteURL.absoluteString, "https://leizikang.github.io/SugarWatt/api/equivalents.json")
        XCTAssertFalse(config.links.isEmpty)

        // Ensure no legacy repository or commercial domain URLs leak into bundled metadata
        XCTAssertFalse(config.websiteURL.absoluteString.contains("levicraft.app"))
        for link in config.links {
            XCTAssertFalse(link.url.absoluteString.contains("LeiZiKang/KangCharge"))
            XCTAssertFalse(link.url.absoluteString.contains("levicraft.app"))
        }
    }

    func testChangelogFiltersByPlatform() {
        let macLog = AppMetadataStore.changelog(for: .macOS)
        let iosLog = AppMetadataStore.changelog(for: .iOS)
        XCTAssertFalse(macLog.isEmpty)
        XCTAssertFalse(iosLog.isEmpty)
        XCTAssertTrue(macLog.allSatisfy { $0.platforms.contains(.macOS) })
        XCTAssertTrue(iosLog.allSatisfy { $0.platforms.contains(.iOS) || $0.platforms.contains(.watchOS) })
    }
}
