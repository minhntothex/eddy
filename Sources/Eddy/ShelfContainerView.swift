import AppKit
import SwiftUI

/// AppKit container for the shelf content: receives file drops and reports the pointer entering/leaving.
/// Drags out start from `DragHandle` inside the content.
final class ShelfContainerView: NSView {
    private let store: ShelfStore
    private let onHover: (Bool) -> Void
    private var hoverArea: NSTrackingArea?
    private static let fileURLsOnly: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]

    init<Content: View>(store: ShelfStore, content rootView: Content, onHover: @escaping (Bool) -> Void) {
        self.store = store
        self.onHover = onHover
        super.init(frame: .zero)
        trackHover()
        wantsLayer = true
        layer?.cornerRadius = 8

        let content = NSHostingView(rootView: rootView)
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        content.unregisterDraggedTypes() // drops must reach this view, not SwiftUI's hosting view

        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    private func trackHover(assumeInside: Bool = false) {
        if let hoverArea { removeTrackingArea(hoverArea) }
        // Eddy is never active. The visible rect follows panel resizes.
        var options: NSTrackingArea.Options = [.mouseEnteredAndExited, .activeAlways, .inVisibleRect]
        if assumeInside { options.insert(.assumeInside) }
        let area = NSTrackingArea(rect: .zero, options: options, owner: self)
        hoverArea = area
        addTrackingArea(area)
    }

    override func mouseEntered(with event: NSEvent) { onHover(true) }
    override func mouseExited(with event: NSEvent) { onHover(false) }

    // MARK: NSDraggingDestination

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let operation = acceptedOperation(for: sender)
        setHighlighted(operation != [])
        if operation != [] { onHover(true) }
        return operation
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        acceptedOperation(for: sender)
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        setHighlighted(false)
        onHover(false)
    }

    override func draggingEnded(_ sender: NSDraggingInfo) {
        setHighlighted(false)
        guard let window, window.frame.contains(NSEvent.mouseLocation) else {
            onHover(false)
            return
        }
        // A drag can skip mouseEntered. Make the next exit count even after a stationary drop.
        trackHover(assumeInside: true)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        setHighlighted(false)
        let urls = sender.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: Self.fileURLsOnly) as? [URL] ?? []
        store.add(urls)
        return !urls.isEmpty
    }

    /// Accepts only drags that carry file URLs. The shelf just references the files,
    /// so prefer an operation that does not suggest copying.
    private func acceptedOperation(for sender: NSDraggingInfo) -> NSDragOperation {
        guard sender.draggingPasteboard.canReadObject(forClasses: [NSURL.self], options: Self.fileURLsOnly) else { return [] }
        let allowed = sender.draggingSourceOperationMask
        for operation: NSDragOperation in [.generic, .link, .copy] where allowed.contains(operation) {
            return operation
        }
        return []
    }

    private func setHighlighted(_ highlighted: Bool) {
        layer?.borderWidth = highlighted ? 2 : 0
        layer?.borderColor = NSColor.controlAccentColor.cgColor
    }
}
