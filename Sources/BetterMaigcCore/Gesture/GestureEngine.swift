import Foundation

public struct GestureEngine: Sendable {
    public struct Configuration: Equatable, Sendable {
        public var tapMaximumDuration: TimeInterval = 0.300
        public var tapMaximumMovement: Float = 0.040
        public var swipeMinimumDisplacement: Float = 0.080
        public var swipeAxisRatio: Float = 1.500
        public var dropoutTolerance: TimeInterval = 0.030
        public var cooldown: TimeInterval = 0.350

        public init() {}
    }

    private struct Candidate: Sendable {
        let startedAt: TimeInterval
        var lastFrameAt: TimeInterval
        let initialCentroid: SIMD2<Float>
        let initialPositions: [Int32: SIMD2<Float>]
        var maximumFingerMovement: Float = 0
        var didTrigger = false
    }

    private let configuration: Configuration
    private var candidate: Candidate?
    private var lastTriggerAt: TimeInterval?

    public init(configuration: Configuration = .init()) {
        self.configuration = configuration
    }

    public mutating func process(_ frame: TouchFrame) -> GestureID? {
        if frame.touches.isEmpty {
            return finishCandidate(at: frame.timestamp)
        }

        guard frame.touches.count == 3 else {
            candidate = nil
            return nil
        }

        if let current = candidate,
           frame.timestamp - current.lastFrameAt > configuration.dropoutTolerance {
            candidate = nil
        }

        if candidate == nil {
            candidate = Candidate(
                startedAt: frame.timestamp,
                lastFrameAt: frame.timestamp,
                initialCentroid: centroid(of: frame.touches),
                initialPositions: Dictionary(
                    uniqueKeysWithValues: frame.touches.map { ($0.id, $0.position) }
                )
            )
            return nil
        }

        guard var current = candidate else { return nil }
        current.lastFrameAt = frame.timestamp
        current.maximumFingerMovement = max(
            current.maximumFingerMovement,
            maximumMovement(in: frame.touches, from: current.initialPositions)
        )
        candidate = current

        guard !current.didTrigger else { return nil }
        let delta = centroid(of: frame.touches) - current.initialCentroid
        guard let gesture = swipeGesture(for: delta), canTrigger(at: frame.timestamp) else {
            return nil
        }

        candidate?.didTrigger = true
        lastTriggerAt = frame.timestamp
        return gesture
    }

    private mutating func finishCandidate(at timestamp: TimeInterval) -> GestureID? {
        defer { candidate = nil }
        guard let candidate, !candidate.didTrigger else { return nil }
        guard timestamp - candidate.startedAt <= configuration.tapMaximumDuration else {
            return nil
        }
        guard candidate.maximumFingerMovement <= configuration.tapMaximumMovement else {
            return nil
        }
        guard canTrigger(at: timestamp) else { return nil }

        lastTriggerAt = timestamp
        return .threeFingerTap
    }

    private func canTrigger(at timestamp: TimeInterval) -> Bool {
        guard let lastTriggerAt else { return true }
        return timestamp - lastTriggerAt >= configuration.cooldown
    }

    private func swipeGesture(for delta: SIMD2<Float>) -> GestureID? {
        let horizontal = abs(delta.x)
        let vertical = abs(delta.y)

        if horizontal >= configuration.swipeMinimumDisplacement,
           horizontal >= vertical * configuration.swipeAxisRatio {
            return delta.x < 0 ? .swipeLeft : .swipeRight
        }

        if vertical >= configuration.swipeMinimumDisplacement,
           vertical >= horizontal * configuration.swipeAxisRatio {
            return delta.y < 0 ? .swipeDown : .swipeUp
        }

        return nil
    }

    private func centroid(of touches: [TouchPoint]) -> SIMD2<Float> {
        touches.reduce(.zero) { $0 + $1.position } / Float(touches.count)
    }

    private func maximumMovement(
        in touches: [TouchPoint],
        from initialPositions: [Int32: SIMD2<Float>]
    ) -> Float {
        touches.reduce(0) { result, touch in
            guard let start = initialPositions[touch.id] else {
                return .infinity
            }
            return max(result, distance(touch.position, start))
        }
    }

    private func distance(_ lhs: SIMD2<Float>, _ rhs: SIMD2<Float>) -> Float {
        let delta = lhs - rhs
        return (delta.x * delta.x + delta.y * delta.y).squareRoot()
    }
}

