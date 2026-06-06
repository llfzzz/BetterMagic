import Testing
@testable import BetterMagicApp

struct AppVersionTests {
    @Test func readsDisplayVersionFromInfoDictionary() {
        let version = AppVersion.displayVersion(
            infoDictionary: ["CFBundleShortVersionString": "0.2.0"]
        )

        #expect(version == "0.2.0")
    }

    @Test func fallsBackWhenDisplayVersionIsMissing() {
        let version = AppVersion.displayVersion(infoDictionary: [:])

        #expect(version == "0.0.0")
    }
}
