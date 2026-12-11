import AppKit
import Testing
@testable import Eddy

struct DragEndRuleTests {
    @Test func cancelledDragKeepsShelf() {
        #expect(!shouldClearShelf(afterDragWith: [], shiftHeld: false))
    }

    @Test func acceptedDragClearsShelf() {
        #expect(shouldClearShelf(afterDragWith: .move, shiftHeld: false))
        #expect(shouldClearShelf(afterDragWith: .copy, shiftHeld: false))
        #expect(shouldClearShelf(afterDragWith: .generic, shiftHeld: false))
    }

    @Test func shiftKeepsShelfEvenWhenAccepted() {
        #expect(!shouldClearShelf(afterDragWith: .move, shiftHeld: true))
    }
}
