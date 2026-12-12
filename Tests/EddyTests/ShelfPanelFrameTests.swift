import AppKit
import Testing
@testable import Eddy

struct ShelfPanelFrameTests {
    let size = NSSize(width: 200, height: 220)
    let screen = NSRect(x: 0, y: 0, width: 1440, height: 875)

    @Test func placesPanelRightOfPointerVerticallyCentered() {
        let frame = ShelfPanelController.frame(size: size, near: NSPoint(x: 500, y: 400), within: screen)
        #expect(frame == NSRect(x: 516, y: 290, width: 200, height: 220))
    }

    @Test func flipsToLeftOfPointerNearRightEdge() {
        let frame = ShelfPanelController.frame(size: size, near: NSPoint(x: 1400, y: 400), within: screen)
        #expect(frame == NSRect(x: 1184, y: 290, width: 200, height: 220)) // 1400 - 16 - 200
    }

    @Test func staysInsideTopAndBottomEdges() {
        let top = ShelfPanelController.frame(size: size, near: NSPoint(x: 500, y: 870), within: screen)
        #expect(top.maxY == screen.maxY)
        let bottom = ShelfPanelController.frame(size: size, near: NSPoint(x: 500, y: 5), within: screen)
        #expect(bottom.minY == screen.minY)
    }

    @Test func worksOnSecondaryScreenWithNegativeOrigin() {
        let left = NSRect(x: -1920, y: 100, width: 1920, height: 1080)
        let frame = ShelfPanelController.frame(size: size, near: NSPoint(x: -10, y: 120), within: left)
        #expect(left.contains(frame))
        #expect(frame.maxX <= -10) // flipped left of the pointer, not onto the other screen
    }
}

struct ShelfPanelResizeTests {
    let screen = NSRect(x: 0, y: 0, width: 1440, height: 875)
    let expanded = NSSize(width: 200, height: 220)

    @Test func growsAroundTheCompactPanelCenter() {
        let frame = ShelfPanelController.frame(size: expanded, centeredOn: NSPoint(x: 500, y: 400), within: screen)
        #expect(frame == NSRect(x: 400, y: 290, width: 200, height: 220))
    }

    @Test func growingNearACornerStaysOnScreen() {
        let frame = ShelfPanelController.frame(size: expanded, centeredOn: NSPoint(x: 1420, y: 20), within: screen)
        #expect(frame == NSRect(x: 1240, y: 0, width: 200, height: 220))
    }
}
