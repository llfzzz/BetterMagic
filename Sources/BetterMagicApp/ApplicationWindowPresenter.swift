import AppKit

@MainActor
protocol ApplicationActivating: AnyObject {
    func activate()
    func bringWindowToFront(titled title: String)
}

@MainActor
final class ApplicationWindowPresenter {
    private let application: ApplicationActivating
    private let schedule: (@escaping @MainActor () -> Void) -> Void

    init(
        application: ApplicationActivating,
        schedule: @escaping (@escaping @MainActor () -> Void) -> Void = {
            action in
            DispatchQueue.main.async {
                action()
            }
        }
    ) {
        self.application = application
        self.schedule = schedule
    }

    convenience init() {
        self.init(application: NSApplicationActivation())
    }

    func present(windowTitled title: String) {
        application.activate()
        schedule { [application] in
            application.activate()
            application.bringWindowToFront(titled: title)
        }
    }
}

@MainActor
private final class NSApplicationActivation: ApplicationActivating {
    func activate() {
        NSApp.activate(ignoringOtherApps: true)
    }

    func bringWindowToFront(titled title: String) {
        NSApp.windows
            .first(where: { $0.title == title })?
            .makeKeyAndOrderFront(nil)
    }
}
