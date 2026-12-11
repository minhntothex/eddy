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

    @Test func ignoresNonFileURLs() {
        let store = ShelfStore()
        store.add([URL(string: "https://example.com")!])
        #expect(store.items.isEmpty)
    }
}
