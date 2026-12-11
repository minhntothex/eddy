import QuickLookThumbnailing
import SwiftUI

struct ShelfContentView: View {
    @ObservedObject var store: ShelfStore
    let onDragOutEnded: (NSDragOperation) -> Void

    var body: some View {
        Group {
            if store.items.isEmpty {
                Text("Drop files here")
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 12) {
                    // Most recently added file on top.
                    StackView(items: store.items.suffix(3).reversed())
                        .overlay(DragHandle(urls: { store.items.map(\.url) }, onEnded: onDragOutEnded))
                    Text(store.items.count == 1 ? "1 item" : "\(store.items.count) items")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 16) // clear the transparent title bar
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Up to three thumbnails fanned out like a pile of papers; `items[0]` is on top.
struct StackView: View {
    let items: [ShelfItem]
    private let fan: [(angle: Double, x: CGFloat)] = [(0, 0), (-8, -10), (8, 10)]

    var body: some View {
        ZStack {
            ForEach(Array(items.enumerated()).reversed(), id: \.element.id) { index, item in
                ThumbnailView(url: item.url, side: 88)
                    .rotationEffect(.degrees(fan[index].angle))
                    .offset(x: fan[index].x)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
            }
        }
        .frame(width: 130, height: 120)
        .contentShape(Rectangle())
    }
}

/// File icon at once, replaced by a Quick Look thumbnail when the file has one (images, PDFs, videos…).
struct ThumbnailView: View {
    let url: URL
    let side: CGFloat
    @State private var thumbnail: NSImage?

    var body: some View {
        Image(nsImage: thumbnail ?? NSWorkspace.shared.icon(forFile: url.path))
            .resizable()
            .aspectRatio(contentMode: .fit)
            .frame(width: side, height: side)
            .task(id: url) {
                let request = QLThumbnailGenerator.Request(
                    fileAt: url,
                    size: CGSize(width: side, height: side),
                    scale: NSScreen.main?.backingScaleFactor ?? 2,
                    representationTypes: .thumbnail
                )
                // No thumbnail (folders, unknown types) throws: keep the icon.
                thumbnail = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
            }
    }
}
