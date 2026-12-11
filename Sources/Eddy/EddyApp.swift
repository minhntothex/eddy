import SwiftUI

@main
struct EddyApp: App {
    var body: some Scene {
        MenuBarExtra("Eddy", systemImage: "square.stack") {
            Button("Open Shelf") {}
                .disabled(true)
            Divider()
            Button("Quit Eddy") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}
