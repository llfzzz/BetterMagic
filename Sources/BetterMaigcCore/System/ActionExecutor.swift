import AppKit
import ApplicationServices
import CoreGraphics

public enum ActionExecutorError: Error, Equatable, LocalizedError {
    case accessibilityPermissionRequired
    case applicationNotFound(String)
    case eventCreationFailed
    case dockNotificationFailed(String)

    public var errorDescription: String? {
        switch self {
        case .accessibilityPermissionRequired:
            return "需要辅助功能权限。请在系统设置 > 隐私与安全性 > 辅助功能中允许 BetterMaigc。"
        case let .applicationNotFound(bundleID):
            return "找不到要打开的应用：\(bundleID)"
        case .eventCreationFailed:
            return "无法创建系统输入事件。"
        case let .dockNotificationFailed(notification):
            return "无法触发系统导航动作：\(notification)"
        }
    }
}

public enum DockNotification: String, Equatable, Sendable {
    case missionControl = "com.apple.expose.awake"
    case showDesktop = "com.apple.showdesktop.awake"
}

public protocol DockNotificationPosting: AnyObject {
    func post(_ notification: DockNotification) throws
}

public enum PostedInput: Equatable, Sendable {
    case middleClick
    case shortcut(KeyChord)
    case system(SystemAction)
}

public protocol InputEventPosting: AnyObject {
    func post(_ input: PostedInput) throws
}

public protocol ApplicationLaunching: AnyObject {
    func launch(bundleID: String) throws
}

public protocol ActionExecuting: AnyObject {
    func execute(_ action: GestureAction) throws
}

public final class ActionExecutor: ActionExecuting {
    private let permission: AccessibilityAuthorizing
    private let eventSink: InputEventPosting
    private let applicationLauncher: ApplicationLaunching

    public init(
        permission: AccessibilityAuthorizing,
        eventSink: InputEventPosting,
        applicationLauncher: ApplicationLaunching
    ) {
        self.permission = permission
        self.eventSink = eventSink
        self.applicationLauncher = applicationLauncher
    }

    public convenience init() {
        self.init(
            permission: AccessibilityPermission(),
            eventSink: CoreGraphicsEventSink(),
            applicationLauncher: WorkspaceApplicationLauncher()
        )
    }

    public func execute(_ action: GestureAction) throws {
        guard action != .disabled else { return }
        guard permission.isTrusted else {
            throw ActionExecutorError.accessibilityPermissionRequired
        }

        switch action {
        case .disabled:
            return
        case .middleClick:
            try eventSink.post(.middleClick)
        case let .shortcut(chord):
            try eventSink.post(.shortcut(chord))
        case let .system(action):
            try eventSink.post(.system(action))
        case let .launchApp(bundleID):
            try applicationLauncher.launch(bundleID: bundleID)
        }
    }
}

public final class CoreGraphicsEventSink: InputEventPosting {
    private let dockNotifications: DockNotificationPosting

    public init(
        dockNotifications: DockNotificationPosting = CoreDockNotificationSink()
    ) {
        self.dockNotifications = dockNotifications
    }

    public func post(_ input: PostedInput) throws {
        switch input {
        case .middleClick:
            try postMiddleClick()
        case let .shortcut(chord):
            try postKeyChord(chord)
        case .system(.missionControl):
            try dockNotifications.post(.missionControl)
        case .system(.showDesktop):
            try dockNotifications.post(.showDesktop)
        case let .system(action):
            try postKeyChord(action.keyChord)
        }
    }

    private func postMiddleClick() throws {
        let location = CGEvent(source: nil)?.location ?? .zero
        guard let down = CGEvent(
            mouseEventSource: nil,
            mouseType: .otherMouseDown,
            mouseCursorPosition: location,
            mouseButton: .center
        ), let up = CGEvent(
            mouseEventSource: nil,
            mouseType: .otherMouseUp,
            mouseCursorPosition: location,
            mouseButton: .center
        ) else {
            throw ActionExecutorError.eventCreationFailed
        }
        down.setIntegerValueField(.mouseEventButtonNumber, value: 2)
        up.setIntegerValueField(.mouseEventButtonNumber, value: 2)
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    private func postKeyChord(_ chord: KeyChord) throws {
        guard let down = CGEvent(
            keyboardEventSource: nil,
            virtualKey: CGKeyCode(chord.keyCode),
            keyDown: true
        ), let up = CGEvent(
            keyboardEventSource: nil,
            virtualKey: CGKeyCode(chord.keyCode),
            keyDown: false
        ) else {
            throw ActionExecutorError.eventCreationFailed
        }
        let flags = chord.modifiers.cgEventFlags
        down.flags = flags
        up.flags = flags
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }
}

public final class CoreDockNotificationSink: DockNotificationPosting {
    public init() {}

    public func post(_ notification: DockNotification) throws {
        guard coreDockSendNotification(notification.rawValue as CFString, 0)
            == .success
        else {
            throw ActionExecutorError.dockNotificationFailed(notification.rawValue)
        }
    }
}

@_silgen_name("CoreDockSendNotification")
private func coreDockSendNotification(
    _ notification: CFString,
    _ unknown: Int32
) -> CGError

public final class WorkspaceApplicationLauncher: ApplicationLaunching {
    public init() {}

    public func launch(bundleID: String) throws {
        guard let url = NSWorkspace.shared.urlForApplication(
            withBundleIdentifier: bundleID
        ) else {
            throw ActionExecutorError.applicationNotFound(bundleID)
        }
        NSWorkspace.shared.openApplication(
            at: url,
            configuration: .init()
        )
    }
}

private extension Set where Element == KeyModifier {
    var cgEventFlags: CGEventFlags {
        reduce(into: CGEventFlags()) { flags, modifier in
            switch modifier {
            case .command:
                flags.insert(.maskCommand)
            case .control:
                flags.insert(.maskControl)
            case .option:
                flags.insert(.maskAlternate)
            case .shift:
                flags.insert(.maskShift)
            }
        }
    }
}

private extension SystemAction {
    var keyChord: KeyChord {
        switch self {
        case .missionControl:
            return KeyChord(keyCode: 126, modifiers: [.control])
        case .showDesktop:
            return KeyChord(keyCode: 103)
        case .applicationSwitcher:
            return KeyChord(keyCode: 48, modifiers: [.command])
        case .minimizeWindow:
            return KeyChord(keyCode: 46, modifiers: [.command])
        case .closeWindow:
            return KeyChord(keyCode: 13, modifiers: [.command])
        case .playPause:
            return KeyChord(keyCode: 100)
        case .volumeUp:
            return KeyChord(keyCode: 72)
        case .volumeDown:
            return KeyChord(keyCode: 73)
        }
    }
}
