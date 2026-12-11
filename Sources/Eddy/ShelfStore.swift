import Foundation

struct ShelfItem: Identifiable, Equatable {
    let id = UUID()
    let url: URL
}

/// Items on the open shelf, kept in memory only (plan §4).
final class ShelfStore: ObservableObject {
    @Published private(set) var items: [ShelfItem] = []

    /// Appends file URLs in order, skipping ones already on the shelf.
    func add(_ urls: [URL]) {
        var known = Set(items.map { $0.url.standardizedFileURL })
        for url in urls where url.isFileURL {
            let key = url.standardizedFileURL
            guard known.insert(key).inserted else { continue }
            items.append(ShelfItem(url: key))
        }
    }

    func remove(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
    }

    func removeAll() {
        items.removeAll()
    }

    /// After a single item was dragged out: a Finder move leaves nothing at the original path, a copy does
    /// (Findings → Step 6). Removes the item only when its file is gone.
    func removeIfMoved(_ item: ShelfItem, fileExists: (String) -> Bool = FileManager.default.fileExists(atPath:)) {
        if !fileExists(item.url.path) { remove(item) }
    }
}
