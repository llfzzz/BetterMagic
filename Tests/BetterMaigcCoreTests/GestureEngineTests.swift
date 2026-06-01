import Foundation
import Testing
@testable import BetterMaigcCore

struct GestureEngineTests {
    private func frame(
        _ timestamp: TimeInterval,
        _ positions: [SIMD2<Float>]
    ) -> TouchFrame {
        TouchFrame(
            deviceID: 112,
            timestamp: timestamp,
            touches: positions.enumerated().map {
                TouchPoint(id: Int32($0.offset), phase: .touching, position: $0.element)
            }
        )
    }

    private let base: [SIMD2<Float>] = [
        .init(0.30, 0.50),
        .init(0.50, 0.50),
        .init(0.70, 0.50),
    ]

    @Test func recognizesThreeFingerTapOnRelease() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.10, base)) == nil)
        #expect(engine.process(frame(0.20, [])) == .threeFingerTap)
    }

    @Test(arguments: [
        (SIMD2<Float>(-0.10, 0), GestureID.swipeLeft),
        (SIMD2<Float>(0.10, 0), GestureID.swipeRight),
        (SIMD2<Float>(0, 0.10), GestureID.swipeUp),
        (SIMD2<Float>(0, -0.10), GestureID.swipeDown),
    ])
    func recognizesDirectionalSwipes(
        delta: SIMD2<Float>,
        gesture: GestureID
    ) {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.02, base.map { $0 + delta })) == gesture)
        #expect(engine.process(frame(0.03, base.map { $0 + delta * 1.2 })) == nil)
        #expect(engine.process(frame(0.30, [])) == nil)
    }

    @Test func rejectsDiagonalSwipe() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.02, base.map { $0 + SIMD2<Float>(0.10, 0.09) })) == nil)
        #expect(engine.process(frame(0.20, [])) == nil)
    }

    @Test func rejectsTapWhenAnyFingerMovesTooFar() {
        var engine = GestureEngine()
        var moved = base
        moved[0] += SIMD2<Float>(0.05, 0)

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.02, moved)) == nil)
        #expect(engine.process(frame(0.20, [])) == nil)
    }

    @Test func cancelsCandidateWhenMoreThanThreeFingersAppear() {
        var engine = GestureEngine()
        let fourFingers = base + [SIMD2<Float>(0.85, 0.50)]

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.02, fourFingers)) == nil)
        #expect(engine.process(frame(0.20, [])) == nil)
    }

    @Test func enforcesCooldownAcrossSequences() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.10, [])) == .threeFingerTap)
        #expect(engine.process(frame(0.20, base)) == nil)
        #expect(engine.process(frame(0.25, [])) == nil)
        #expect(engine.process(frame(0.50, base)) == nil)
        #expect(engine.process(frame(0.60, [])) == .threeFingerTap)
    }

    @Test func toleratesShortFrameGapButCancelsLongGap() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.02, base.map { $0 + SIMD2<Float>(0.10, 0) })) == .swipeRight)

        var secondEngine = GestureEngine()
        #expect(secondEngine.process(frame(0.00, base)) == nil)
        #expect(secondEngine.process(frame(0.04, base.map { $0 + SIMD2<Float>(0.10, 0) })) == nil)
    }
}
