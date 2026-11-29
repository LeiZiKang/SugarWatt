import XCTest
@testable import KangChargeCore

final class AppMetadataTests: XCTestCase {
    func testBundledJSONDecodesCleanlyWithCanonicalSugarWattURLs() {
        let config = AppMetadataStore.current
        XCTAssertEqual(config.appName, "SugarWatt")
        XCTAssertEqual(config.repositoryURL.absoluteString, "https://github.com/LeiZiKang/SugarWatt")
        XCTAssertEqual(config.releasesURL.absoluteString, "https://github.com/LeiZiKang/SugarWatt/releases")
        XCTAssertEqual(config.releasesAPIURL.absoluteString, "https://api.github.com/repos/LeiZiKang/SugarWatt/releases?per_page=30")
        XCTAssertFalse(config.links.isEmpty)

        // Ensure no legacy repository URLs leak into bundled metadata
        for link in config.links {
            XCTAssertFalse(link.url.absoluteString.contains("LeiZiKang/KangCharge"))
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
