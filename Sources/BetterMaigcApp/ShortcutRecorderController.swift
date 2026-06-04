import AppKit
import BetterMaigcCore
import Combine

struct ShortcutRecordingEvent {
    let keyCode: UInt16
    let modifiers: Set<KeyModifier>
}

@MainActor
protocol ShortcutRecordingMonitoring: AnyObject {
    func start(_ handler: @escaping (ShortcutRecordingEvent) -> Void) -> Any?
    func stop(_ monitor: Any)
}

@MainActor
final class ShortcutRecorderController: ObservableObject {
    @Published private(set) var isRecording = false

    private let monitor: ShortcutRecordingMonitoring
    private var activeMonitor: Any?
    private var onRecord: ((KeyChord) -> Void)?
    private var onCancel: (() -> Void)?

    init(monitor: ShortcutRecordingMonitoring? = nil) {
        self.monitor = monitor ?? NSEventShortcutRecordingMonitor()
    }

    func start(
        onRecord: @escaping (KeyChord) -> Void,
        onCancel: (() -> Void)? = nil
    ) {
        cancel()
        self.onRecord = onRecord
        self.onCancel = onCancel
        isRecording = true
        activeMonitor = monitor.start { [weak self] event in
            self?.receive(event)
        }
    }

    func cancel() {
        if let activeMonitor {
            monitor.stop(activeMonitor)
            self.activeMonitor = nil
        }
        onRecord = nil
        onCancel = nil
        isRecording = false
    }

    private func receive(_ event: ShortcutRecordingEvent) {
        guard event.keyCode != 53 else {
            let onCancel = onCancel
            cancel()
            onCancel?()
            return
        }
        let onRecord = onRecord
        cancel()
        onRecord?(KeyChord(keyCode: event.keyCode, modifiers: event.modifiers))
    }
}

@MainActor
private final class NSEventShortcutRecordingMonitor: ShortcutRecordingMonitoring {
    func start(_ handler: @escaping (ShortcutRecordingEvent) -> Void) -> Any? {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            handler(
                ShortcutRecordingEvent(
                    keyCode: event.keyCode,
                    modifiers: event.modifierFlags.shortcutKeyModifiers
                )
            )
            return nil
        }
    }

    func stop(_ monitor: Any) {
        NSEvent.removeMonitor(monitor)
    }
}

private extension NSEvent.ModifierFlags {
    var shortcutKeyModifiers: Set<KeyModifier> {
        var result = Set<KeyModifier>()
        if contains(.command) { result.insert(.command) }
        if contains(.control) { result.insert(.control) }
        if contains(.option) { result.insert(.option) }
        if contains(.shift) { result.insert(.shift) }
        return result
    }
}
