import BetterMagicCore
import Foundation
import Testing
@testable import BetterMagicApp

@MainActor
struct AppUpdateTests {
    @Test func forwardsManualUpdateChecksToUpdater() {
        let checker = UpdateCheckerSpy()
        let model = AppModel(
            store: ProfileStore(directoryURL: temporaryDirectory()),
            updateChecker: checker,
            startsServices: false
        )

        model.checkForUpdates()

        #expect(checker.checkCount == 1)
    }
}

@MainActor
private final class UpdateCheckerSpy: UpdateChecking {
    private(set) var checkCount = 0

    func checkForUpdates() {
        checkCount += 1
    }
}

private func temporaryDirectory() -> URL {
    FileManager.default.temporaryDirectory.appending(
        path: UUID().uuidString,
        directoryHint: .isDirectory
    )
}
