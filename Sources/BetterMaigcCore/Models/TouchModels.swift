import Foundation

public enum TouchPhase: Int32, Sendable {
    case notTracking = 0
    case starting = 1
    case hovering = 2
    case making = 3
    case touching = 4
    case breaking = 5
    case lingering = 6
    case leaving = 7
}

public struct TouchPoint: Equatable, Sendable {
    public let id: Int32
    public let phase: TouchPhase
    public let position: SIMD2<Float>

    public init(id: Int32, phase: TouchPhase, position: SIMD2<Float>) {
        self.id = id
        self.phase = phase
        self.position = position
    }
}

public struct TouchFrame: Equatable, Sendable {
    public let deviceID: UInt64
    public let timestamp: TimeInterval
    public let touches: [TouchPoint]

    public init(deviceID: UInt64, timestamp: TimeInterval, touches: [TouchPoint]) {
        self.deviceID = deviceID
        self.timestamp = timestamp
        self.touches = touches
    }
}

public enum GestureID: String, CaseIterable, Codable, Hashable, Sendable {
    case twoFingerTap
    case twoFingerSwipeLeft
    case twoFingerSwipeRight
    case twoFingerSwipeUp
    case twoFingerSwipeDown
    case threeFingerTap
    case swipeLeft
    case swipeRight
    case swipeUp
    case swipeDown
    case fourFingerTap
    case fourFingerSwipeLeft
    case fourFingerSwipeRight
    case fourFingerSwipeUp
    case fourFingerSwipeDown
}
