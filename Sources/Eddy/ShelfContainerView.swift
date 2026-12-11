import AppKit
import SwiftUI

/// AppKit container for the shelf content: receives file drops (and, from Step 4, starts drags out).
final class ShelfContainerView: NSView {
    private let store: ShelfStore
    private static let fileURLsOnly: [NSPasteboard.ReadingOptionKey: Any] = [.urlReadingFileURLsOnly: true]

    init(store: ShelfStore) {
        self.store = store
        super.init(frame: .zero)
        wantsLayer = true
        layer?.cornerRadius = 8

        let content = NSHostingView(rootView: ShelfContentView(store: store))
        content.frame = bounds
        content.autoresizingMask = [.width, .height]
        addSubview(content)
        content.unregisterDraggedTypes() // drops must reach this view, not SwiftUI's hosting view

        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    // MARK: NSDraggingDestination

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        let operation = acceptedOperation(for: sender)
        setHighlighted(operation != [])
        return operation
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        acceptedOperation(for: sender)
    }

    override func draggingExited(_ sender: NSDraggingInfo?) {
        setHighlighted(false)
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

struct ShelfContentView: View {
    @ObservedObject var store: ShelfStore

    var body: some View {
        if store.items.isEmpty {
            Text("Drop files here")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(store.items) { item in
                        Text(item.url.lastPathComponent)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.top, 28) // clear the transparent title bar
                .padding(.bottom, 12)
            }
        }
    }
}
