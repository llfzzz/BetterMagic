import Foundation
import Testing
@testable import BetterMagicCore

struct MultitouchAdapterTests {
    @Test func subscribesRegistryConfirmedDeviceAndForwardsFrames() throws {
        let runtime = RuntimeStub(
            descriptors: [.init(deviceID: 11, familyID: 112)]
        )
        let inventory = InventoryStub(ids: [11])
        let scheduler = SchedulerStub()
        let adapter = MultitouchAdapter(
            runtimeFactory: { runtime },
            inventory: inventory,
            scheduler: scheduler
        )
        var received: [TouchFrame] = []
        adapter.onFrame = { received.append($0) }

        try adapter.start()
        runtime.emit(.init(deviceID: 11, timestamp: 1, touches: []))

        #expect(runtime.subscribedDeviceIDs == [11])
        #expect(adapter.status == .listening(deviceCount: 1))
        #expect(received.map(\.deviceID) == [11])
    }

    @Test func reportsNoMagicMouseWithoutGuessing() throws {
        let runtime = RuntimeStub(
            descriptors: [.init(deviceID: 12, familyID: 110)]
        )
        let adapter = MultitouchAdapter(
            runtimeFactory: { runtime },
            inventory: InventoryStub(ids: []),
            scheduler: SchedulerStub()
        )

        try adapter.start()

        #expect(runtime.subscribedDeviceIDs.isEmpty)
        #expect(adapter.status == .noMagicMouse)
    }

    @Test func pollingConnectsMouseThatAppearsLater() throws {
        let runtime = RuntimeStub(
            descriptors: [.init(deviceID: 11, familyID: 112)]
        )
        let inventory = InventoryStub(ids: [])
        let scheduler = SchedulerStub()
        let adapter = MultitouchAdapter(
            runtimeFactory: { runtime },
            inventory: inventory,
            scheduler: scheduler
        )
        try adapter.start()
        #expect(adapter.status == .noMagicMouse)

        inventory.ids = [11]
        scheduler.fire()

        #expect(runtime.subscribedDeviceIDs == [11])
        #expect(adapter.status == .listening(deviceCount: 1))
    }

    @Test func pollingDoesNotResubscribeWhenDeviceSetIsUnchanged() throws {
        let runtime = RuntimeStub(
            descriptors: [.init(deviceID: 11, familyID: 112)]
        )
        let scheduler = SchedulerStub()
        let adapter = MultitouchAdapter(
            runtimeFactory: { runtime },
            inventory: InventoryStub(ids: [11]),
            scheduler: scheduler
        )

        try adapter.start()
        scheduler.fire()

        #expect(runtime.updateCallCount == 1)
    }

    @Test func stopUnsubscribesAndCancelsPolling() throws {
        let runtime = RuntimeStub(
            descriptors: [.init(deviceID: 11, familyID: 112)]
        )
        let scheduler = SchedulerStub()
        let adapter = MultitouchAdapter(
            runtimeFactory: { runtime },
            inventory: InventoryStub(ids: [11]),
            scheduler: scheduler
        )
        try adapter.start()

        adapter.stop()

        #expect(runtime.stopCallCount == 1)
        #expect(scheduler.token.didCancel)
        #expect(adapter.status == .idle)
    }

    @Test func reportsUnsupportedWhenRuntimeCannotLoad() {
        let adapter = MultitouchAdapter(
            runtimeFactory: { throw MultitouchRuntimeError.frameworkUnavailable },
            inventory: InventoryStub(ids: []),
            scheduler: SchedulerStub()
        )

        #expect(throws: MultitouchRuntimeError.frameworkUnavailable) {
            try adapter.start()
        }
        #expect(adapter.status == .unsupported)
    }
}

private final class RuntimeStub: MultitouchRuntimeProviding {
    var descriptors: [MultitouchDeviceDescriptor]
    var subscribedDeviceIDs: Set<UInt64> = []
    var stopCallCount = 0
    var updateCallCount = 0
    private var frameHandler: ((TouchFrame) -> Void)?

    init(descriptors: [MultitouchDeviceDescriptor]) {
        self.descriptors = descriptors
    }

    func updateSubscriptions(
        deviceIDs: Set<UInt64>,
        onFrame: @escaping (TouchFrame) -> Void
    ) throws {
        updateCallCount += 1
        subscribedDeviceIDs = deviceIDs
        frameHandler = onFrame
    }

    func stop() {
        stopCallCount += 1
        subscribedDeviceIDs = []
        frameHandler = nil
    }

    func emit(_ frame: TouchFrame) {
        frameHandler?(frame)
    }
}

private final class InventoryStub: MagicMouseInventoryProviding {
    var ids: Set<UInt64>

    init(ids: Set<UInt64>) {
        self.ids = ids
    }

    func connectedMagicMouseIDs() -> Set<UInt64> {
        ids
    }
}

private final class SchedulerStub: RepeatingScheduling {
    let token = CancellationStub()
    private var block: (() -> Void)?

    func schedule(every interval: TimeInterval, _ block: @escaping () -> Void) -> Cancelling {
        self.block = block
        return token
    }

    func fire() {
        block?()
    }
}

private final class CancellationStub: Cancelling {
    var didCancel = false

    func cancel() {
        didCancel = true
    }
}
