import CoreFoundation
import Darwin
import Foundation

public enum MultitouchRuntimeError: Error, Equatable {
    case frameworkUnavailable
    case symbolUnavailable(String)
}

public final class MultitouchRuntime: MultitouchRuntimeProviding {
    public static let defaultPath =
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"

    private let handle: UnsafeMutableRawPointer
    private let createList: DeviceCreateList
    private let registerCallback: RegisterCallback
    private let unregisterCallback: UnregisterCallback
    private let startDevice: StartDevice
    private let stopDevice: StopDevice
    private let releaseDevice: ReleaseDevice
    private let getFamilyID: GetFamilyID
    private let getDeviceID: GetDeviceID
    private var retainedDeviceList: CFMutableArray?
    private var subscriptions: [Subscription] = []

    public init(path: String = MultitouchRuntime.defaultPath) throws {
        guard let handle = dlopen(path, RTLD_NOW | RTLD_LOCAL) else {
            throw MultitouchRuntimeError.frameworkUnavailable
        }

        do {
            self.handle = handle
            createList = try Self.load("MTDeviceCreateList", from: handle)
            registerCallback = try Self.load("MTRegisterContactFrameCallback", from: handle)
            unregisterCallback = try Self.load("MTUnregisterContactFrameCallback", from: handle)
            startDevice = try Self.load("MTDeviceStart", from: handle)
            stopDevice = try Self.load("MTDeviceStop", from: handle)
            releaseDevice = try Self.load("MTDeviceRelease", from: handle)
            getFamilyID = try Self.load("MTDeviceGetFamilyID", from: handle)
            getDeviceID = try Self.load("MTDeviceGetDeviceID", from: handle)
        } catch {
            dlclose(handle)
            throw error
        }
    }

    public var descriptors: [MultitouchDeviceDescriptor] {
        guard let list = createList()?.takeRetainedValue() else { return [] }
        return devices(in: list).compactMap(descriptor(for:))
    }

    public func updateSubscriptions(
        deviceIDs: Set<UInt64>,
        onFrame: @escaping (TouchFrame) -> Void
    ) throws {
        stop()
        guard !deviceIDs.isEmpty,
              let list = createList()?.takeRetainedValue()
        else {
            return
        }

        retainedDeviceList = list
        for device in devices(in: list) {
            guard let descriptor = descriptor(for: device),
                  deviceIDs.contains(descriptor.deviceID)
            else {
                continue
            }

            MultitouchCallbackRegistry.shared.add(
                device: device,
                deviceID: descriptor.deviceID,
                handler: onFrame
            )
            registerCallback(device, multitouchFrameCallback)
            startDevice(device, 0)
            subscriptions.append(.init(device: device))
        }
    }

    public func stop() {
        for subscription in subscriptions {
            unregisterCallback(subscription.device, multitouchFrameCallback)
            stopDevice(subscription.device)
            MultitouchCallbackRegistry.shared.remove(device: subscription.device)
            releaseDevice(subscription.device)
        }
        subscriptions.removeAll()
        retainedDeviceList = nil
    }

    deinit {
        stop()
        dlclose(handle)
    }

    private func devices(in list: CFMutableArray) -> [MTDeviceRef] {
        (0 ..< CFArrayGetCount(list)).compactMap {
            CFArrayGetValueAtIndex(list, $0)
                .map { UnsafeMutableRawPointer(mutating: $0) }
        }
    }

    private func descriptor(for device: MTDeviceRef) -> MultitouchDeviceDescriptor? {
        var familyID: Int32 = 0
        var deviceID: UInt64 = 0
        getFamilyID(device, &familyID)
        guard getDeviceID(device, &deviceID) == 0 else { return nil }
        return .init(deviceID: deviceID, familyID: familyID)
    }

    private static func load<T>(
        _ name: String,
        from handle: UnsafeMutableRawPointer
    ) throws -> T {
        guard let symbol = dlsym(handle, name) else {
            throw MultitouchRuntimeError.symbolUnavailable(name)
        }
        return unsafeBitCast(symbol, to: T.self)
    }
}

private typealias MTDeviceRef = UnsafeMutableRawPointer
private typealias DeviceCreateList = @convention(c) () -> Unmanaged<CFMutableArray>?
private typealias RawFrameCallback = @convention(c) (
    MTDeviceRef?,
    UnsafeRawPointer?,
    Int32,
    Double,
    Int32
) -> Void
private typealias RegisterCallback = @convention(c) (MTDeviceRef, RawFrameCallback) -> Void
private typealias UnregisterCallback = @convention(c) (MTDeviceRef, RawFrameCallback) -> Void
private typealias StartDevice = @convention(c) (MTDeviceRef, Int32) -> Void
private typealias StopDevice = @convention(c) (MTDeviceRef) -> Void
private typealias ReleaseDevice = @convention(c) (MTDeviceRef) -> Void
private typealias GetFamilyID = @convention(c) (MTDeviceRef, UnsafeMutablePointer<Int32>) -> Void
private typealias GetDeviceID = @convention(c) (MTDeviceRef, UnsafeMutablePointer<UInt64>) -> Int32

private struct Subscription {
    let device: MTDeviceRef
}

private struct MTRawPoint {
    let x: Float
    let y: Float
}

private struct MTRawVector {
    let position: MTRawPoint
    let velocity: MTRawPoint
}

private struct MTRawTouch {
    let frame: Int32
    let timestamp: Double
    let identifier: Int32
    let stage: Int32
    let fingerID: Int32
    let handID: Int32
    let normalizedVector: MTRawVector
    let total: Float
    let pressure: Float
    let angle: Float
    let majorAxis: Float
    let minorAxis: Float
    let absoluteVector: MTRawVector
    let unknown14: Int32
    let unknown15: Int32
    let density: Float
}

private let multitouchFrameCallback: RawFrameCallback = {
    device,
    touches,
    count,
    timestamp,
    _ in
    guard let device else { return }
    MultitouchCallbackRegistry.shared.handle(
        device: device,
        touches: touches,
        count: count,
        timestamp: timestamp
    )
}

private final class MultitouchCallbackRegistry {
    static let shared = MultitouchCallbackRegistry()

    private struct Entry {
        let deviceID: UInt64
        let handler: (TouchFrame) -> Void
    }

    private let lock = NSLock()
    private var entries: [UInt: Entry] = [:]

    func add(
        device: MTDeviceRef,
        deviceID: UInt64,
        handler: @escaping (TouchFrame) -> Void
    ) {
        lock.withLock {
            entries[UInt(bitPattern: device)] = .init(
                deviceID: deviceID,
                handler: handler
            )
        }
    }

    func remove(device: MTDeviceRef) {
        lock.withLock {
            entries[UInt(bitPattern: device)] = nil
        }
    }

    func handle(
        device: MTDeviceRef,
        touches: UnsafeRawPointer?,
        count: Int32,
        timestamp: TimeInterval
    ) {
        guard let entry = lock.withLock({
            entries[UInt(bitPattern: device)]
        }) else {
            return
        }

        let points: [TouchPoint]
        if let touches, count > 0 {
            points = UnsafeBufferPointer(
                start: touches.assumingMemoryBound(to: MTRawTouch.self),
                count: Int(count)
            ).map {
                TouchPoint(
                    id: $0.identifier,
                    phase: TouchPhase(rawValue: $0.stage) ?? .notTracking,
                    position: .init(
                        $0.normalizedVector.position.x,
                        $0.normalizedVector.position.y
                    )
                )
            }
        } else {
            points = []
        }

        entry.handler(
            .init(deviceID: entry.deviceID, timestamp: timestamp, touches: points)
        )
    }
}
