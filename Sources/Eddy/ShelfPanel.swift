import AppKit

/// Floating panel that never activates the app, so the app the user is working in keeps focus.
final class ShelfPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(origin: .zero, size: ShelfPanelController.compactSize),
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
        standardWindowButton(.miniaturizeButton)?.isHidden = true
        standardWindowButton(.zoomButton)?.isHidden = true
    }
}

/// Whether the shelf shows its compact or its full content.
final class ShelfLayout: ObservableObject {
    @Published var isExpanded = false
}

final class ShelfPanelController {
    static let compactSize = NSSize(width: 100, height: 110)
    static let expandedSize = NSSize(width: 200, height: 220)

    let store = ShelfStore()
    private let layout = ShelfLayout()
    private let panel = ShelfPanel()
    private var pendingHover: DispatchWorkItem?

    init() {
        let content = ShelfContentView(
            store: store,
            layout: layout,
            onDragAllEnded: { [weak self] operation in self?.dragAllEnded(with: operation) },
            onDragItemEnded: { [weak self] item in self?.dragItemEnded(item) },
            onClearAll: { [weak self] in self?.clear() }
        )
        panel.contentView = ShelfContainerView(store: store, content: content) { [weak self] inside in
            self?.hoverChanged(inside: inside)
        }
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
        if !panel.isVisible {
            applyLayout(expanded: false) // also reset after closing the expanded panel
        }
        if !panel.isVisible || movingToPointer {
            let pointer = NSEvent.mouseLocation
            let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
            let size = layout.isExpanded ? Self.expandedSize : Self.compactSize
            if let bounds = screen?.visibleFrame {
                panel.setFrame(Self.frame(size: size, near: pointer, within: bounds), display: false)
            }
        }
        panel.orderFrontRegardless() // shows without activating Eddy
    }

    func hide() {
        pendingHover?.cancel()
        panel.orderOut(nil)
    }

    // MARK: Compact ↔ expanded

    /// Expands shortly after the pointer enters (ignores a pointer just passing over),
    /// shrinks a little after it leaves (no flicker at the edge).
    private func hoverChanged(inside: Bool) {
        pendingHover?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.setExpanded(inside) }
        pendingHover = work
        DispatchQueue.main.asyncAfter(deadline: .now() + (inside ? 0.15 : 0.4), execute: work)
    }

    private func setExpanded(_ expanded: Bool) {
        guard expanded != layout.isExpanded, panel.isVisible else { return }
        // Never shrink under a drag out of the shelf: its drag source view would go away mid-drag.
        if !expanded && NSEvent.pressedMouseButtons != 0 {
            hoverChanged(inside: false)
            return
        }
        let size = expanded ? Self.expandedSize : Self.compactSize
        let bounds = (panel.screen ?? NSScreen.main)?.visibleFrame ?? panel.frame
        let frame = Self.frame(size: size, centeredOn: NSPoint(x: panel.frame.midX, y: panel.frame.midY), within: bounds)
        // Resize first when growing and last when shrinking, so the content never lays out in the wrong size.
        if !expanded { applyLayout(expanded: false) }
        panel.setFrame(frame, display: true, animate: true)
        if expanded { applyLayout(expanded: true) }
    }

    private func applyLayout(expanded: Bool) {
        panel.standardWindowButton(.closeButton)?.isHidden = !expanded
        layout.isExpanded = expanded
    }

    // MARK: Geometry

    /// Places a panel of `size` to the right of `point` (left if there is no room), kept fully inside `bounds`.
    static func frame(size: NSSize, near point: NSPoint, within bounds: NSRect, gap: CGFloat = 16) -> NSRect {
        var x = point.x + gap
        if x + size.width > bounds.maxX { x = point.x - gap - size.width }
        return clamp(NSRect(x: x, y: point.y - size.height / 2, width: size.width, height: size.height), within: bounds)
    }

    /// A frame of `size` around `center`, kept fully inside `bounds` (compact ↔ expanded resizing).
    static func frame(size: NSSize, centeredOn center: NSPoint, within bounds: NSRect) -> NSRect {
        clamp(NSRect(x: center.x - size.width / 2, y: center.y - size.height / 2, width: size.width, height: size.height), within: bounds)
    }

    private static func clamp(_ rect: NSRect, within bounds: NSRect) -> NSRect {
        var rect = rect
        rect.origin.x = min(max(rect.minX, bounds.minX), bounds.maxX - rect.width)
        rect.origin.y = min(max(rect.minY, bounds.minY), bounds.maxY - rect.height)
        return rect
    }
}
