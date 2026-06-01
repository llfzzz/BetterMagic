import AppKit

public protocol FrontmostApplicationProviding: AnyObject {
    var frontmostBundleID: String? { get }
}

public final class WorkspaceFrontmostApplication: FrontmostApplicationProviding {
    public init() {}

    public var frontmostBundleID: String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }
}

public final class GestureCoordinator {
    public var onError: ((Error) -> Void)?
    public var onGesture: ((GestureID) -> Void)?
    public var onActionExecuted: ((GestureAction) -> Void)?
    public private(set) var configuration: ProfileConfiguration

    private var engine = GestureEngine()
    private let executor: ActionExecuting
    private let frontmostApplication: FrontmostApplicationProviding

    public init(
        configuration: ProfileConfiguration,
        executor: ActionExecuting = ActionExecutor(),
        frontmostApplication: FrontmostApplicationProviding = WorkspaceFrontmostApplication()
    ) {
        self.configuration = configuration
        self.executor = executor
        self.frontmostApplication = frontmostApplication
    }

    public func update(configuration: ProfileConfiguration) {
        self.configuration = configuration
        engine = GestureEngine()
    }

    public func handle(_ frame: TouchFrame) {
        guard !configuration.isPaused else { return }
        guard let gesture = engine.process(frame) else { return }
        onGesture?(gesture)

        let action = ProfileResolver(configuration: configuration).action(
            for: gesture,
            frontmostBundleID: frontmostApplication.frontmostBundleID
        )
        do {
            try executor.execute(action)
            onActionExecuted?(action)
        } catch {
            onError?(error)
        }
    }
}
