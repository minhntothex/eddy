import AppKit

/// Floating panel that never activates the app, so the app the user is working in keeps focus.
final class ShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 220),
            styleMask: [.nonactivatingPanel, .titled, .closable, .utilityWindow, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        level = .floating
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        hidesOnDeactivate = false // Eddy is never the active app, so this must stay off.
        isReleasedWhenClosed = false
        isMovableByWindowBackground = true
        titleVisibility = .hidden
        titlebarAppearsTransparent = true
    }
}

final class ShelfPanelController {
    let store = ShelfStore()
    private let panel = ShelfPanel()

    init() {
        let content = ShelfContentView(
            store: store,
            onDragAllEnded: { [weak self] operation in self?.dragAllEnded(with: operation) },
            onDragItemEnded: { [weak self] item in self?.dragItemEnded(item) },
            onClearAll: { [weak self] in self?.clear() }
        )
        panel.contentView = ShelfContainerView(store: store, content: content)
    }

    private func dragAllEnded(with operation: NSDragOperation) {
        if shouldClearShelf(afterDragWith: operation, shiftHeld: NSEvent.modifierFlags.contains(.shift)) {
            clear()
        } else {
            removeMovedSoon(store.items) // Shift kept the shelf open: drop what Finder moved, keep copies
        }
    }

    /// The shelf stays open after a single-item drag; only a moved item leaves it (plan §4).
    private func dragItemEnded(_ item: ShelfItem) {
        removeMovedSoon([item])
    }

    /// A same-volume Finder move is already done when the drag ends; 0.5 s is a safety margin (Findings → Step 6).
    private func removeMovedSoon(_ dragged: [ShelfItem]) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [store] in
            store.removeMoved(dragged)
        }
    }

    private func clear() {
        store.removeAll()
        hide()
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        isVisible ? hide() : show()
    }

    /// Shows the panel next to the pointer. An already visible panel stays where it is,
    /// unless `movingToPointer` (a shake: the user wants it under the drag).
    func show(movingToPointer: Bool = false) {
        store.refreshMissing()
        if !panel.isVisible || movingToPointer {
            let pointer = NSEvent.mouseLocation
            let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
            if let bounds = screen?.visibleFrame {
                panel.setFrame(Self.frame(size: panel.frame.size, near: pointer, within: bounds), display: false)
            }
        }
        panel.orderFrontRegardless() // shows without activating Eddy
    }

    func hide() {
        panel.orderOut(nil)
    }

    /// Places a panel of `size` to the right of `point` (left if there is no room), kept fully inside `bounds`.
    static func frame(size: NSSize, near point: NSPoint, within bounds: NSRect, gap: CGFloat = 16) -> NSRect {
        var x = point.x + gap
        if x + size.width > bounds.maxX { x = point.x - gap - size.width }
        var y = point.y - size.height / 2
        x = min(max(x, bounds.minX), bounds.maxX - size.width)
        y = min(max(y, bounds.minY), bounds.maxY - size.height)
        return NSRect(origin: NSPoint(x: x, y: y), size: size)
    }
}
