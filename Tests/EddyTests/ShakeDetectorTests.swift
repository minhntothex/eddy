import CoreGraphics
import Foundation
import Testing
@testable import Eddy

/// Samples arrive at ~50 events/s (Step 1 findings).
private let step: TimeInterval = 0.02

/// Number of shakes detected when feeding `xs`, one sample every `step` seconds.
private func shakes(_ xs: [CGFloat]) -> Int {
    var detector = ShakeDetector()
    return xs.indices.filter { detector.feed(x: xs[$0], time: Double($0) * step) }.count
}

/// Back-and-forth movement: `amplitude` points each way, `half` seconds per direction.
private func wave(amplitude: CGFloat, half: TimeInterval, duration: TimeInterval) -> [CGFloat] {
    stride(from: 0, to: duration, by: step).map { t in
        let phase = (t / (2 * half)).truncatingRemainder(dividingBy: 1)
        return amplitude * 2 * CGFloat(phase < 0.5 ? phase : 1 - phase)
    }
}

/// Moves linearly from `from` to `to` in `duration` seconds.
private func line(_ from: CGFloat, _ to: CGFloat, duration: TimeInterval) -> [CGFloat] {
    let n = Int(duration / step)
    return (1...n).map { from + (to - from) * CGFloat($0) / CGFloat(n) }
}

@Test func quickShakeTriggersOnce() {
    #expect(shakes(wave(amplitude: 100, half: 0.12, duration: 0.6)) == 1)
}

@Test func smallShakeTriggersWithinTwoCycles() {
    #expect(shakes([0, 26, 0, 26, 0]) == 1)
}

@Test func earlyShakeWaitsForFileConfirmation() {
    var detector = ShakeDetector()
    for (i, x) in [CGFloat(0), 50, 0, 50, 0].enumerated() {
        let triggered = detector.feed(x: x, time: Double(i) * step, isFileDrag: false)
        #expect(!triggered)
    }
    var delayed = detector
    let confirmed = detector.feed(x: 0, time: 0.16, isFileDrag: true)
    let expired = delayed.feed(x: 0, time: 1, isFileDrag: true)
    #expect(confirmed)
    #expect(!expired)
}

@Test func relaxedShakeTriggersWithinTwoCycles() {
    #expect(shakes(wave(amplitude: 80, half: 0.28, duration: 1.12)) == 1)
}

@Test func continuedShakeIsLimitedByTheCooldown() {
    #expect(shakes(wave(amplitude: 100, half: 0.12, duration: 1.2)) == 1)
}

@Test func endingCooldownDoesNotReplayAShake() {
    let movement = wave(amplitude: 100, half: 0.12, duration: 1.2)
    #expect(shakes(movement + Array(repeating: movement.last!, count: 20)) == 1)
}

@Test func slowBackAndForthDoesNotTrigger() {
    #expect(shakes(wave(amplitude: 200, half: 0.4, duration: 3)) == 0)
}

@Test func straightDragDoesNotTrigger() {
    #expect(shakes(line(0, 800, duration: 1)) == 0)
}

@Test func jitterDoesNotTrigger() {
    #expect(shakes(wave(amplitude: 20, half: 0.04, duration: 2)) == 0)
}

@Test func overshootAndCorrectDoesNotTrigger() {
    // Drag to a target, overshoot, come back, nudge forward again: two quick reversals.
    let xs = line(0, 400, duration: 0.4) + line(400, 340, duration: 0.1) + line(340, 380, duration: 0.1)
    #expect(shakes(xs) == 0)
}

@Test func resetForgetsEarlierMovement() {
    var detector = ShakeDetector()
    let xs = wave(amplitude: 100, half: 0.12, duration: 0.3) // two reversals
    for (i, x) in xs.enumerated() { _ = detector.feed(x: x, time: Double(i) * step) }
    detector.reset()
    // One more quick reversal after the reset is not a shake.
    let t0 = Double(xs.count) * step
    let more = line(0, 100, duration: 0.12) + line(100, 0, duration: 0.12)
    #expect(more.indices.allSatisfy { !detector.feed(x: more[$0], time: t0 + Double($0) * step) })
}
