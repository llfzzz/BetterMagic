import Testing
@testable import BetterMagicCore

struct GestureCoordinatorTests {
    private let touches = [
        TouchPoint(id: 1, phase: .touching, position: .init(0.30, 0.50)),
        TouchPoint(id: 2, phase: .touching, position: .init(0.50, 0.50)),
        TouchPoint(id: 3, phase: .touching, position: .init(0.70, 0.50)),
    ]

    @Test func executesResolvedGestureAction() {
        let executor = ExecutorStub()
        var profile = ProfileConfiguration.default
        profile.globalMappings[.threeFingerTap] = .middleClick
        let coordinator = GestureCoordinator(
            configuration: profile,
            executor: executor,
            frontmostApplication: FrontmostApplicationStub(bundleID: "com.apple.finder")
        )

        coordinator.handle(.init(deviceID: 11, timestamp: 0, touches: touches))
        coordinator.handle(.init(deviceID: 11, timestamp: 0.1, touches: []))

        #expect(executor.actions == [.middleClick])
    }

    @Test func respectsApplicationOverride() {
        let executor = ExecutorStub()
        var profile = ProfileConfiguration.default
        profile.globalMappings[.threeFingerTap] = .middleClick
        profile.appOverrides["com.apple.Safari"] = [.threeFingerTap: .disabled]
        let coordinator = GestureCoordinator(
            configuration: profile,
            executor: executor,
            frontmostApplication: FrontmostApplicationStub(bundleID: "com.apple.Safari")
        )

        coordinator.handle(.init(deviceID: 11, timestamp: 0, touches: touches))
        coordinator.handle(.init(deviceID: 11, timestamp: 0.1, touches: []))

        #expect(executor.actions.isEmpty)
    }

    @Test func doesNotExecuteUnconfiguredGesture() {
        let executor = ExecutorStub()
        let coordinator = GestureCoordinator(
            configuration: .default,
            executor: executor,
            frontmostApplication: FrontmostApplicationStub(bundleID: nil)
        )

        coordinator.handle(.init(deviceID: 11, timestamp: 0, touches: touches))
        coordinator.handle(.init(deviceID: 11, timestamp: 0.1, touches: []))

        #expect(executor.actions.isEmpty)
    }

    @Test func reportsRecognizedGestureBeforeExecutingAction() {
        let executor = ExecutorStub()
        var profile = ProfileConfiguration.default
        profile.globalMappings[.threeFingerTap] = .middleClick
        let coordinator = GestureCoordinator(
            configuration: profile,
            executor: executor,
            frontmostApplication: FrontmostApplicationStub(bundleID: nil)
        )
        var recognized: [GestureID] = []
        coordinator.onGesture = { recognized.append($0) }

        coordinator.handle(.init(deviceID: 11, timestamp: 0, touches: touches))
        coordinator.handle(.init(deviceID: 11, timestamp: 0.1, touches: []))

        #expect(recognized == [.threeFingerTap])
    }

    @Test func reportsSuccessfullyExecutedAction() {
        let executor = ExecutorStub()
        var profile = ProfileConfiguration.default
        profile.globalMappings[.threeFingerTap] = .middleClick
        let coordinator = GestureCoordinator(
            configuration: profile,
            executor: executor,
            frontmostApplication: FrontmostApplicationStub(bundleID: nil)
        )
        var executed: [GestureAction] = []
        coordinator.onActionExecuted = { executed.append($0) }

        coordinator.handle(.init(deviceID: 11, timestamp: 0, touches: touches))
        coordinator.handle(.init(deviceID: 11, timestamp: 0.1, touches: []))

        #expect(executed == [.middleClick])
    }
}

private final class ExecutorStub: ActionExecuting {
    var actions: [GestureAction] = []

    func execute(_ action: GestureAction) throws {
        actions.append(action)
    }
}

private final class FrontmostApplicationStub: FrontmostApplicationProviding {
    let bundleID: String?

    init(bundleID: String?) {
        self.bundleID = bundleID
    }

    var frontmostBundleID: String? {
        bundleID
    }
}
