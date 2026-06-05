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

    private let twoFingerBase: [SIMD2<Float>] = [
        .init(0.40, 0.50),
        .init(0.60, 0.50),
    ]

    private let fourFingerBase: [SIMD2<Float>] = [
        .init(0.20, 0.50),
        .init(0.40, 0.50),
        .init(0.60, 0.50),
        .init(0.80, 0.50),
    ]

    @Test func recognizesThreeFingerTapOnRelease() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, base)) == nil)
        #expect(engine.process(frame(0.10, base)) == nil)
        #expect(engine.process(frame(0.20, [])) == .threeFingerTap)
    }

    @Test(arguments: [
        (2, GestureID.twoFingerTap),
        (3, GestureID.threeFingerTap),
        (4, GestureID.fourFingerTap),
    ])
    func recognizesSupportedFingerTaps(
        fingerCount: Int,
        gesture: GestureID
    ) {
        var engine = GestureEngine()
        let touches = basePositions(count: fingerCount)

        #expect(engine.process(frame(0.00, touches)) == nil)
        #expect(engine.process(frame(0.10, touches)) == nil)
        #expect(engine.process(frame(0.20, [])) == gesture)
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

    @Test(arguments: [
        (2, SIMD2<Float>(-0.10, 0), GestureID.twoFingerSwipeLeft),
        (2, SIMD2<Float>(0.10, 0), GestureID.twoFingerSwipeRight),
        (2, SIMD2<Float>(0, 0.10), GestureID.twoFingerSwipeUp),
        (2, SIMD2<Float>(0, -0.10), GestureID.twoFingerSwipeDown),
        (3, SIMD2<Float>(-0.10, 0), GestureID.swipeLeft),
        (3, SIMD2<Float>(0.10, 0), GestureID.swipeRight),
        (3, SIMD2<Float>(0, 0.10), GestureID.swipeUp),
        (3, SIMD2<Float>(0, -0.10), GestureID.swipeDown),
        (4, SIMD2<Float>(-0.10, 0), GestureID.fourFingerSwipeLeft),
        (4, SIMD2<Float>(0.10, 0), GestureID.fourFingerSwipeRight),
        (4, SIMD2<Float>(0, 0.10), GestureID.fourFingerSwipeUp),
        (4, SIMD2<Float>(0, -0.10), GestureID.fourFingerSwipeDown),
    ])
    func recognizesSupportedFingerSwipes(
        fingerCount: Int,
        delta: SIMD2<Float>,
        gesture: GestureID
    ) {
        var engine = GestureEngine()
        let touches = basePositions(count: fingerCount)

        #expect(engine.process(frame(0.00, touches)) == nil)
        #expect(engine.process(frame(0.02, touches.map { $0 + delta })) == gesture)
        #expect(engine.process(frame(0.03, touches.map { $0 + delta * 1.2 })) == nil)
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

    @Test func cancelsCandidateWhenFingerCountChanges() {
        var engine = GestureEngine()

        #expect(engine.process(frame(0.00, twoFingerBase)) == nil)
        #expect(engine.process(frame(0.02, base)) == nil)
        #expect(engine.process(frame(0.20, [])) == nil)
    }

    @Test(arguments: [1, 5])
    func rejectsUnsupportedFingerCounts(fingerCount: Int) {
        var engine = GestureEngine()
        let touches = basePositions(count: fingerCount)

        #expect(engine.process(frame(0.00, touches)) == nil)
        #expect(engine.process(frame(0.02, touches.map { $0 + SIMD2<Float>(0.10, 0) })) == nil)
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

    @Test func preservesLegacyThreeFingerRawValues() throws {
        let json = """
        ["threeFingerTap","swipeLeft","swipeRight","swipeUp","swipeDown"]
        """.data(using: .utf8)!

        let decoded = try JSONDecoder().decode([GestureID].self, from: json)

        #expect(decoded == [.threeFingerTap, .swipeLeft, .swipeRight, .swipeUp, .swipeDown])
    }

    private func basePositions(count: Int) -> [SIMD2<Float>] {
        switch count {
        case 2:
            twoFingerBase
        case 3:
            base
        case 4:
            fourFingerBase
        default:
            (0..<count).map { .init(0.20 + Float($0) * 0.12, 0.50) }
        }
    }
}
