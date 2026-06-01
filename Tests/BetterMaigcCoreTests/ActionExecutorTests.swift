import Testing
@testable import BetterMaigcCore

struct ActionExecutorTests {
    @Test func rejectsActionWhenAccessibilityPermissionIsMissing() {
        let permission = PermissionStub(isTrusted: false)
        let events = EventSinkStub()
        let executor = ActionExecutor(
            permission: permission,
            eventSink: events,
            applicationLauncher: ApplicationLauncherStub()
        )

        #expect(throws: ActionExecutorError.accessibilityPermissionRequired) {
            try executor.execute(.middleClick)
        }
        #expect(events.inputs.isEmpty)
    }

    @Test func explainsHowToGrantMissingAccessibilityPermission() {
        #expect(
            ActionExecutorError.accessibilityPermissionRequired.localizedDescription
                == "需要辅助功能权限。请在系统设置 > 隐私与安全性 > 辅助功能中允许 BetterMaigc。"
        )
    }

    @Test func routesSupportedInputActions() throws {
        let events = EventSinkStub()
        let executor = ActionExecutor(
            permission: PermissionStub(isTrusted: true),
            eventSink: events,
            applicationLauncher: ApplicationLauncherStub()
        )

        try executor.execute(.middleClick)
        try executor.execute(.shortcut(.nextTab))
        try executor.execute(.system(.missionControl))

        #expect(events.inputs == [
            .middleClick,
            .shortcut(.nextTab),
            .system(.missionControl),
        ])
    }

    @Test func routesApplicationLaunch() throws {
        let launcher = ApplicationLauncherStub()
        let executor = ActionExecutor(
            permission: PermissionStub(isTrusted: true),
            eventSink: EventSinkStub(),
            applicationLauncher: launcher
        )

        try executor.execute(.launchApp(bundleID: "com.apple.Safari"))

        #expect(launcher.bundleIDs == ["com.apple.Safari"])
    }

    @Test func disabledActionDoesNotRequirePermission() throws {
        let executor = ActionExecutor(
            permission: PermissionStub(isTrusted: false),
            eventSink: EventSinkStub(),
            applicationLauncher: ApplicationLauncherStub()
        )

        try executor.execute(.disabled)
    }

    @Test func routesDockManagedSystemActionsThroughDockNotifications() throws {
        let notifications = DockNotificationSinkStub()
        let events = CoreGraphicsEventSink(dockNotifications: notifications)

        try events.post(.system(.missionControl))
        try events.post(.system(.showDesktop))

        #expect(notifications.notifications == [
            .missionControl,
            .showDesktop,
        ])
    }
}

private final class PermissionStub: AccessibilityAuthorizing {
    let isTrusted: Bool

    init(isTrusted: Bool) {
        self.isTrusted = isTrusted
    }

    func prompt() {}
}

private final class EventSinkStub: InputEventPosting {
    var inputs: [PostedInput] = []

    func post(_ input: PostedInput) throws {
        inputs.append(input)
    }
}

private final class ApplicationLauncherStub: ApplicationLaunching {
    var bundleIDs: [String] = []

    func launch(bundleID: String) throws {
        bundleIDs.append(bundleID)
    }
}

private final class DockNotificationSinkStub: DockNotificationPosting {
    var notifications: [DockNotification] = []

    func post(_ notification: DockNotification) throws {
        notifications.append(notification)
    }
}
