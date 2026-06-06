import Foundation

public enum MultitouchAdapterStatus: Equatable, Sendable {
    case idle
    case unsupported
    case noMagicMouse
    case listening(deviceCount: Int)
    case paused
    case failed(String)
}

public protocol TouchFrameSource: AnyObject {
    var onFrame: ((TouchFrame) -> Void)? { get set }
    func start() throws
    func stop()
}

public protocol MultitouchRuntimeProviding: AnyObject {
    var descriptors: [MultitouchDeviceDescriptor] { get }
    func updateSubscriptions(
        deviceIDs: Set<UInt64>,
        onFrame: @escaping (TouchFrame) -> Void
    ) throws
    func stop()
}

public protocol MagicMouseInventoryProviding: AnyObject {
    func connectedMagicMouseIDs() -> Set<UInt64>
}

public protocol Cancelling: AnyObject {
    func cancel()
}

public protocol RepeatingScheduling: AnyObject {
    func schedule(
        every interval: TimeInterval,
        _ block: @escaping () -> Void
    ) -> Cancelling
}

public final class MultitouchAdapter: TouchFrameSource {
    public var onFrame: ((TouchFrame) -> Void)?
    public var onStatusChange: ((MultitouchAdapterStatus) -> Void)?
    public private(set) var status: MultitouchAdapterStatus = .idle {
        didSet {
            guard status != oldValue else { return }
            onStatusChange?(status)
        }
    }

    private let runtimeFactory: () throws -> MultitouchRuntimeProviding
    private let inventory: MagicMouseInventoryProviding
    private let scheduler: RepeatingScheduling
    private let selector = MagicMouseDeviceSelector()
    private var runtime: MultitouchRuntimeProviding?
    private var polling: Cancelling?
    private var subscribedDeviceIDs: Set<UInt64>?

    public init(
        runtimeFactory: @escaping () throws -> MultitouchRuntimeProviding = {
            try MultitouchRuntime()
        },
        inventory: MagicMouseInventoryProviding = IORegistryMagicMouseInventory(),
        scheduler: RepeatingScheduling = DispatchRepeatingScheduler()
    ) {
        self.runtimeFactory = runtimeFactory
        self.inventory = inventory
        self.scheduler = scheduler
    }

    public func start() throws {
        stop()

        do {
            runtime = try runtimeFactory()
        } catch MultitouchRuntimeError.frameworkUnavailable {
            status = .unsupported
            throw MultitouchRuntimeError.frameworkUnavailable
        } catch {
            status = .failed(error.localizedDescription)
            throw error
        }

        refreshSubscriptions()
        polling = scheduler.schedule(every: 2) { [weak self] in
            self?.refreshSubscriptions()
        }
    }

    public func pause() {
        polling?.cancel()
        polling = nil
        runtime?.stop()
        runtime = nil
        subscribedDeviceIDs = nil
        status = .paused
    }

    public func stop() {
        polling?.cancel()
        polling = nil
        runtime?.stop()
        runtime = nil
        subscribedDeviceIDs = nil
        status = .idle
    }

    private func refreshSubscriptions() {
        guard let runtime else { return }
        let selected = selector.select(
            from: runtime.descriptors,
            registryMagicMouseIDs: inventory.connectedMagicMouseIDs()
        )
        let ids = Set(selected.map(\.deviceID))

        if ids != subscribedDeviceIDs {
            do {
                try runtime.updateSubscriptions(deviceIDs: ids) { [weak self] frame in
                    self?.onFrame?(frame)
                }
                subscribedDeviceIDs = ids
            } catch {
                status = .failed(error.localizedDescription)
                return
            }
        }

        status = ids.isEmpty ? .noMagicMouse : .listening(deviceCount: ids.count)
    }
}

public final class DispatchRepeatingScheduler: RepeatingScheduling {
    private let queue: DispatchQueue

    public init(queue: DispatchQueue = .main) {
        self.queue = queue
    }

    public func schedule(
        every interval: TimeInterval,
        _ block: @escaping () -> Void
    ) -> Cancelling {
        let source = DispatchSource.makeTimerSource(queue: queue)
        source.schedule(deadline: .now() + interval, repeating: interval)
        source.setEventHandler(handler: block)
        source.resume()
        return DispatchTimerCancellation(source: source)
    }
}

private final class DispatchTimerCancellation: Cancelling {
    private var source: DispatchSourceTimer?

    init(source: DispatchSourceTimer) {
        self.source = source
    }

    func cancel() {
        source?.cancel()
        source = nil
    }

    deinit {
        cancel()
    }
}
