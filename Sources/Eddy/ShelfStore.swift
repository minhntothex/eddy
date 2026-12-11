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

    func removeAll() {
        items.removeAll()
    }
}
