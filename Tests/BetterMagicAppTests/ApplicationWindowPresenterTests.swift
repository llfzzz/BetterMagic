import Testing
@testable import BetterMagicApp

@MainActor
struct ApplicationWindowPresenterTests {
    @Test func activatesApplicationAndBringsDeferredWindowToFront() {
        let application = ApplicationActivationSpy()
        var deferredPresentation: (@MainActor () -> Void)?
        let presenter = ApplicationWindowPresenter(
            application: application,
            schedule: { deferredPresentation = $0 }
        )

        presenter.present(windowTitled: "BetterMagic 设置")
        #expect(application.events == [.activate])

        deferredPresentation?()
        #expect(application.events == [
            .activate,
            .activate,
            .bringWindowToFront("BetterMagic 设置"),
        ])
    }
}

@MainActor
private final class ApplicationActivationSpy: ApplicationActivating {
    enum Event: Equatable {
        case activate
        case bringWindowToFront(String)
    }

    var events: [Event] = []

    func activate() {
        events.append(.activate)
    }

    func bringWindowToFront(titled title: String) {
        events.append(.bringWindowToFront(title))
    }
}
