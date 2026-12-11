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

    /// Items whose file is no longer at its path (renamed, moved or deleted outside Eddy), as of the last refresh.
    @Published private(set) var missing: Set<UUID> = []

    func remove(_ item: ShelfItem) {
        items.removeAll { $0.id == item.id }
        missing.remove(item.id)
    }

    func removeAll() {
        items.removeAll()
        missing.removeAll()
    }

    /// After items were dragged out and the shelf stayed open: a Finder move leaves nothing at the
    /// original path, a copy does (Findings → Step 6). Removes only the items whose file is gone.
    func removeMoved(_ dragged: [ShelfItem], fileExists: (String) -> Bool = FileManager.default.fileExists(atPath:)) {
        for item in dragged where !fileExists(item.url.path) { remove(item) }
    }

    func refreshMissing(fileExists: (String) -> Bool = FileManager.default.fileExists(atPath:)) {
        let now = Set(items.filter { !fileExists($0.url.path) }.map(\.id))
        if now != missing { missing = now }
    }

    /// URLs that can be dragged out right now: refreshes `missing` and leaves those items out.
    func availableURLs(of subset: [ShelfItem]? = nil, fileExists: (String) -> Bool = FileManager.default.fileExists(atPath:)) -> [URL] {
        refreshMissing(fileExists: fileExists)
        return (subset ?? items).filter { !missing.contains($0.id) }.map(\.url)
    }
}
