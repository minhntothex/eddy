import CoreGraphics
import Foundation

/// Recognizes a horizontal shake from a stream of pointer x positions.
/// A shake is several quick direction reversals, each after the pointer travelled
/// at least `minSegment` points, all within `window` seconds.
struct ShakeDetector {
    var minSegment: CGFloat = 30
    var reversalsNeeded = 3
    var window: TimeInterval = 0.5
    var cooldown: TimeInterval = 1

    private var direction: CGFloat = 0 // +1 right, -1 left, 0 not moving yet
    private var start: CGFloat?        // where the first segment began
    private var extreme: CGFloat = 0   // furthest x reached in the current direction
    private var reversals: [TimeInterval] = []
    private var lastShake = -TimeInterval.infinity

    /// Forgets the movement so far (a new drag starts). The cooldown is kept.
    mutating func reset() {
        direction = 0
        start = nil
        reversals = []
    }

    /// Feeds one pointer sample; returns true when it completes a shake.
    mutating func feed(x: CGFloat, time: TimeInterval) -> Bool {
        guard let start else {
            self.start = x
            return false
        }
        if direction == 0 {
            guard abs(x - start) >= minSegment else { return false }
            direction = x > start ? 1 : -1
            extreme = x
            return false
        }
        if (x - extreme) * direction > 0 {
            extreme = x // still going the same way
            return false
        }
        guard (extreme - x) * direction >= minSegment else { return false } // jitter
        direction = -direction
        extreme = x
        reversals.append(time)
        reversals.removeAll { time - $0 > window }
        guard reversals.count >= reversalsNeeded, time - lastShake >= cooldown else { return false }
        lastShake = time
        reversals = []
        return true
    }
}
