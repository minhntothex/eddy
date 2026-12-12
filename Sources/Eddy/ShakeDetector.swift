import CoreGraphics
import Foundation

/// Recognizes a horizontal shake from a stream of pointer x positions.
/// A shake is several quick direction reversals, each after the pointer travelled
/// at least `minSegment` points, all within `window` seconds.
struct ShakeDetector {
    var minSegment: CGFloat = 24
    var reversalsNeeded = 3
    var window: TimeInterval = 0.6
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

    /// Keep early movement while Finder prepares the file URLs, without starting the cooldown.
    mutating func feed(x: CGFloat, time: TimeInterval, isFileDrag: Bool = true) -> Bool {
        recordMovement(x: x, time: time)
        reversals.removeAll { time - $0 > window }
        guard isFileDrag, reversals.count >= reversalsNeeded else { return false }
        if time - lastShake < cooldown {
            // A shake during cooldown must not fire later on a straight drag.
            reversals.removeFirst(reversals.count - reversalsNeeded + 1)
            return false
        }
        lastShake = time
        reversals = []
        return true
    }

    private mutating func recordMovement(x: CGFloat, time: TimeInterval) {
        guard let start else {
            self.start = x
            return
        }
        if direction == 0 {
            guard abs(x - start) >= minSegment else { return }
            direction = x > start ? 1 : -1
            extreme = x
            return
        }
        if (x - extreme) * direction > 0 {
            extreme = x // still going the same way
            return
        }
        guard (extreme - x) * direction >= minSegment else { return } // jitter
        direction = -direction
        extreme = x
        reversals.append(time)
    }
}
