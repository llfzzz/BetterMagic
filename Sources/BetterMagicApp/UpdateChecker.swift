import Sparkle

@MainActor
protocol UpdateChecking: AnyObject {
    func checkForUpdates()
}

@MainActor
final class SparkleUpdateChecker: UpdateChecking {
    private let updaterController: SPUStandardUpdaterController

    init(startingUpdater: Bool = true) {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: startingUpdater,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
    }

    func checkForUpdates() {
        updaterController.checkForUpdates(nil)
    }
}
