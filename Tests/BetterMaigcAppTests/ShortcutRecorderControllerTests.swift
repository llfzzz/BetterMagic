import BetterMaigcCore
import Foundation
import Testing
@testable import BetterMaigcApp

@MainActor
struct ShortcutRecorderControllerTests {
    @Test func recordsNextShortcutAndStopsMonitoring() {
        let monitor = ShortcutRecordingMonitorStub()
        let controller = ShortcutRecorderController(monitor: monitor)
        var recorded: [KeyChord] = []

        controller.start { recorded.append($0) }
        monitor.send(keyCode: 48, modifiers: [.control, .shift])

        #expect(recorded == [.previousTab])
        #expect(!controller.isRecording)
        #expect(monitor.startCount == 1)
        #expect(monitor.stopCount == 1)
    }

    @Test func cancelStopsMonitoringWithoutRecording() {
        let monitor = ShortcutRecordingMonitorStub()
        let controller = ShortcutRecorderController(monitor: monitor)
        var recorded: [KeyChord] = []

        controller.start { recorded.append($0) }
        controller.cancel()

        #expect(recorded.isEmpty)
        #expect(!controller.isRecording)
        #expect(monitor.stopCount == 1)
    }

    @Test func escapeCancelsRecording() {
        let monitor = ShortcutRecordingMonitorStub()
        let controller = ShortcutRecorderController(monitor: monitor)
        var recorded: [KeyChord] = []
        var didCancel = false

        controller.start(
            onRecord: { recorded.append($0) },
            onCancel: { didCancel = true }
        )
        monitor.send(keyCode: 53)

        #expect(recorded.isEmpty)
        #expect(didCancel)
        #expect(!controller.isRecording)
        #expect(monitor.stopCount == 1)
    }
}

@MainActor
private final class ShortcutRecordingMonitorStub: ShortcutRecordingMonitoring {
    private var handler: ((ShortcutRecordingEvent) -> Void)?
    private(set) var startCount = 0
    private(set) var stopCount = 0

    func start(_ handler: @escaping (ShortcutRecordingEvent) -> Void) -> Any? {
        startCount += 1
        self.handler = handler
        return UUID()
    }

    func stop(_ monitor: Any) {
        stopCount += 1
        handler = nil
    }

    func send(keyCode: UInt16, modifiers: Set<KeyModifier> = []) {
        handler?(.init(keyCode: keyCode, modifiers: modifiers))
    }
}
