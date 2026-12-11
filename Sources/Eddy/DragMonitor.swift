import AppKit

/// Watches mouse drags in other apps (no permission needed, see Step 1 findings) and calls
/// `onShake` when the pointer is shaken while files are being dragged.
/// Eddy's own events never reach a global monitor, so drags out of the shelf are ignored.
final class DragMonitor {
    private var monitor: Any?
    private var detector = ShakeDetector()
    private var changeCountAtMouseDown = 0
    private var isFileDrag = false

    init(onShake: @escaping () -> Void) {
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .leftMouseDragged]) { [weak self] event in
            guard let self else { return }
            let pasteboard = NSPasteboard(name: .drag)
            if event.type == .leftMouseDown {
                changeCountAtMouseDown = pasteboard.changeCount
                isFileDrag = false
                detector.reset()
                return
            }
            if !isFileDrag {
                // The drag pasteboard is written ~0.15 s after the drag starts, so check on every event.
                // Text selections and window drags never change it; dragged text has no file URL.
                guard pasteboard.changeCount != changeCountAtMouseDown,
                      pasteboard.types?.contains(.fileURL) == true else { return }
                isFileDrag = true
                detector.reset()
            }
            if detector.feed(x: NSEvent.mouseLocation.x, time: event.timestamp) {
                onShake()
            }
        }
    }

    deinit {
        if let monitor { NSEvent.removeMonitor(monitor) }
    }
}
