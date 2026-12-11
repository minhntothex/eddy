import AppKit
import SwiftUI

/// SwiftUI area that starts an AppKit drag of several files at once
/// (SwiftUI's own `.onDrag` can only drag one item).
struct DragHandle: NSViewRepresentable {
    let urls: () -> [URL]
    let onEnded: (NSDragOperation) -> Void

    func makeNSView(context: Context) -> DragSourceView {
        DragSourceView(urls: urls, onEnded: onEnded)
    }

    func updateNSView(_ view: DragSourceView, context: Context) {
        view.urls = urls
        view.onEnded = onEnded
    }
}

final class DragSourceView: NSView, NSDraggingSource {
    var urls: () -> [URL]
    var onEnded: (NSDragOperation) -> Void
    private var mouseDownEvent: NSEvent?

    init(urls: @escaping () -> [URL], onEnded: @escaping (NSDragOperation) -> Void) {
        self.urls = urls
        self.onEnded = onEnded
        super.init(frame: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // Dragging here must drag the files, not move the panel (it is movable by its background).
    override var mouseDownCanMoveWindow: Bool { false }

    override func mouseDown(with event: NSEvent) {
        mouseDownEvent = event
    }

    override func mouseUp(with event: NSEvent) {
        mouseDownEvent = nil
    }

    override func mouseDragged(with event: NSEvent) {
        guard let down = mouseDownEvent else { return }
        let start = down.locationInWindow, now = event.locationInWindow
        guard hypot(now.x - start.x, now.y - start.y) >= 3 else { return } // ignore click jitter
        mouseDownEvent = nil

        let urls = urls()
        guard !urls.isEmpty else { return }
        let origin = convert(start, from: nil)
        let items = urls.enumerated().map { index, url -> NSDraggingItem in
            let item = NSDraggingItem(pasteboardWriter: url as NSURL)
            let icon = NSWorkspace.shared.icon(forFile: url.path)
            let offset = CGFloat(min(index, 4)) * 4 // small fan so several files read as a pile
            item.setDraggingFrame(NSRect(x: origin.x - 24 + offset, y: origin.y - 24 - offset, width: 48, height: 48), contents: icon)
            return item
        }
        let session = beginDraggingSession(with: items, event: down, source: self)
        session.draggingFormation = .pile
        session.animatesToStartingPositionsOnCancelOrFail = true
    }

    // MARK: NSDraggingSource

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        // Outside: let the destination (Finder) apply its own move/copy rules, ⌥ and ⌘ included.
        // Inside Eddy: nothing, so a drop back onto the shelf counts as a cancel.
        context == .outsideApplication ? [.copy, .move, .generic] : []
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        onEnded(operation)
    }
}

/// After dragging the whole shelf out: a cancelled or refused drag (`operation == []`) keeps the shelf,
/// and holding Shift keeps it on purpose. Any other result closes and clears it (plan §4).
func shouldClearShelf(afterDragWith operation: NSDragOperation, shiftHeld: Bool) -> Bool {
    operation != [] && !shiftHeld
}
