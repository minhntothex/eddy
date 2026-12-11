import Foundation
import Testing
@testable import Eddy

struct ShelfStoreTests {
    @Test func addsFileURLsInOrderAndSkipsDuplicates() {
        let store = ShelfStore()
        let a = URL(fileURLWithPath: "/tmp/a.txt")
        let b = URL(fileURLWithPath: "/tmp/folder", isDirectory: true)

        store.add([a, b, a])
        store.add([URL(fileURLWithPath: "/tmp/./a.txt")]) // same file, different spelling

        #expect(store.items.map(\.url.path) == ["/tmp/a.txt", "/tmp/folder"])
    }

    @Test func removesDraggedItemsOnlyWhenTheirFileIsGone() {
        let store = ShelfStore()
        store.add([URL(fileURLWithPath: "/tmp/moved.txt"), URL(fileURLWithPath: "/tmp/copied.txt")])
        let copied = store.items[1]

        store.removeMoved(store.items, fileExists: { $0 == "/tmp/copied.txt" })

        #expect(store.items == [copied])
    }

    @Test func missingItemsAreFlaggedAndLeftOutOfDrags() {
        let store = ShelfStore()
        store.add([URL(fileURLWithPath: "/tmp/here.txt"), URL(fileURLWithPath: "/tmp/renamed.txt")])
        let renamed = store.items[1]
        let exists: (String) -> Bool = { $0 == "/tmp/here.txt" }

        #expect(store.availableURLs(fileExists: exists).map(\.path) == ["/tmp/here.txt"])
        #expect(store.missing == [renamed.id])
        #expect(store.availableURLs(of: [renamed], fileExists: exists).isEmpty)

        store.remove(renamed) // a missing item can still be removed
        #expect(store.missing.isEmpty)
    }

    @Test func ignoresNonFileURLs() {
        let store = ShelfStore()
        store.add([URL(string: "https://example.com")!])
        #expect(store.items.isEmpty)
    }
}
