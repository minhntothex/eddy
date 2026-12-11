import Carbon.HIToolbox
import SwiftUI

@main
struct EddyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra("Eddy", systemImage: "square.stack") {
            Button("Open Shelf") { appDelegate.shelf.show() }
            Divider()
            Button("Quit Eddy") { NSApplication.shared.terminate(nil) }
                .keyboardShortcut("q")
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    let shelf = ShelfPanelController()
    private var hotKey: HotKey?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // ⌃⌥Space toggles the shelf.
        hotKey = HotKey(keyCode: kVK_Space, modifiers: controlKey | optionKey) { [weak self] in
            self?.shelf.toggle()
        }
        if hotKey == nil {
            NSLog("Eddy: could not register the ⌃⌥Space hotkey; use the menu bar icon instead.")
        }
    }
}
