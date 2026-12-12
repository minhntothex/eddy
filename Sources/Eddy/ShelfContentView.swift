import QuickLookThumbnailing
import SwiftUI

struct ShelfContentView: View {
    @ObservedObject var store: ShelfStore
    @ObservedObject var layout: ShelfLayout
    let onDragAllEnded: (NSDragOperation) -> Void
    let onDragItemEnded: (ShelfItem) -> Void
    let onClearAll: () -> Void
    @State private var showsList = false

    var body: some View {
        Group {
            if !layout.isExpanded {
                compactView
            } else if store.items.isEmpty {
                Text("Drop files here")
                    .foregroundStyle(.secondary)
            } else if showsList {
                listView
            } else {
                stackView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var itemCount: String {
        let count = store.items.count == 1 ? "1 item" : "\(store.items.count) items"
        return store.missing.isEmpty ? count : "\(count) · \(store.missing.count) missing"
    }

    /// Shown until the pointer hovers the shelf: a small Stack and the count, nothing to click.
    /// Files can still be dropped on it.
    private var compactView: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                Image(nsImage: NSApplication.shared.applicationIconImage)
                    .resizable()
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                Text("Eddy")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            if store.items.isEmpty {
                Image(systemName: "tray.and.arrow.down")
                    .font(.title)
                    .foregroundStyle(.secondary)
            } else {
                StackView(items: store.items.suffix(3).reversed(), missing: store.missing, side: 44)
                Text("\(store.items.count)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 6)
        .ignoresSafeArea(edges: .top)
    }

    private var stackView: some View {
        VStack(spacing: 10) {
            // Most recently added file on top. Missing files are left out of the drag.
            StackView(items: store.items.suffix(3).reversed(), missing: store.missing)
                .overlay(DragHandle(urls: { store.availableURLs() }, onEnded: onDragAllEnded))
            HStack(spacing: 6) {
                Text(itemCount)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button { showsList = true } label: { Image(systemName: "list.bullet") }
                    .buttonStyle(.borderless)
                    .help("Show items")
            }
        }
        .padding(.top, 16) // clear the transparent title bar
    }

    private var listView: some View {
        VStack(spacing: 0) {
            HStack {
                Button { showsList = false } label: { Image(systemName: "square.stack") }
                    .help("Show stack")
                Spacer()
                Text(itemCount)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Clear", action: onClearAll)
                    .help("Remove all items and close the shelf")
            }
            .buttonStyle(.borderless)
            .padding(.horizontal, 10)
            .padding(.top, 28) // clear the transparent title bar
            .padding(.bottom, 6)

            Divider()

            ScrollView {
                VStack(spacing: 2) {
                    ForEach(store.items) { item in
                        ItemRow(
                            item: item,
                            isMissing: store.missing.contains(item.id),
                            urls: { store.availableURLs(of: [item]) },
                            onDragEnded: { onDragItemEnded(item) },
                            onRemove: { store.remove(item) }
                        )
                    }
                }
                .padding(6)
            }
        }
    }
}

/// One file: drag the thumbnail and name to drag only this file; ✕ removes it from the shelf.
/// A missing file is dimmed and cannot be dragged.
struct ItemRow: View {
    let item: ShelfItem
    let isMissing: Bool
    let urls: () -> [URL]
    let onDragEnded: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            HStack(spacing: 6) {
                ThumbnailView(url: item.url, side: 28)
                Text(item.url.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Spacer(minLength: 0)
                if isMissing {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.yellow)
                        .help("File not found: it was renamed, moved or deleted")
                }
            }
            .opacity(isMissing ? 0.45 : 1)
            .overlay(DragHandle(urls: urls, onEnded: { _ in onDragEnded() }))

            Button(action: onRemove) {
                Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
            }
            .buttonStyle(.borderless)
            .help("Remove from shelf (the file is not touched)")
        }
        .padding(.horizontal, 4)
    }
}

/// Up to three thumbnails fanned out like a pile of papers; `items[0]` is on top.
struct StackView: View {
    let items: [ShelfItem]
    let missing: Set<UUID>
    var side: CGFloat = 88
    private let fan: [(angle: Double, x: CGFloat)] = [(0, 0), (-8, -0.11), (8, 0.11)] // x as a fraction of `side`

    var body: some View {
        ZStack {
            ForEach(Array(items.enumerated()).reversed(), id: \.element.id) { index, item in
                ThumbnailView(url: item.url, side: side)
                    .opacity(missing.contains(item.id) ? 0.45 : 1)
                    .rotationEffect(.degrees(fan[index].angle))
                    .offset(x: fan[index].x * side)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
            }
        }
        .frame(width: side * 1.48, height: side * 1.36)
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
                // Finder-style decoration (page curl, photo border). Without it a short text file
                // renders as a blank white page.
                request.iconMode = true
                // No thumbnail (folders, unknown types) throws: keep the icon.
                thumbnail = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request).nsImage
            }
    }
}
