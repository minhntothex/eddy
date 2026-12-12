<h1 align="center">
  <img src="Support/Eddy.png" width="144" height="144" alt=""><br>
  Eddy
</h1>

<p align="center">A floating shelf for dragging files between apps on macOS.</p>

Need to attach a PDF from Downloads and three screenshots from your Desktop to the same email? Drop them on Eddy as you find them. Open Mail, then drag the whole stack into your message.

## Features

- **Shake to open.** Shake the pointer from side to side while dragging files. The shelf appears next to the pointer, even if you already opened it elsewhere.
- **A compact shelf.** Hover or drag a file over the shelf to expand it. It shrinks when you move away and follows you across Spaces and full-screen apps.
- **Stack and list views.** Preview files with Quick Look thumbnails, drag everything together, or switch to the list to pick a single item.
- **Duplicate and missing file handling.** Eddy skips duplicate paths and flags files it can no longer find. Missing items stay out of outgoing drags.

Eddy accepts files and folders on disk. Save web images, links, or text as files before adding them.

## Install from source

Eddy runs on **macOS 13 Ventura or later**. Building requires Git and a Swift 6 toolchain. The Xcode Command Line Tools are enough. If you need them, run `xcode-select --install` in Terminal and finish the installation first.

```sh
git clone https://github.com/minhntothex/eddy.git
cd eddy
scripts/install.sh
```

The script builds a release version, quits any running copy of Eddy, replaces `/Applications/Eddy.app`, and launches it. Look for the **ghost in the menu bar**. Eddy has no Dock icon.

The local build is ad-hoc signed. When Eddy reads thumbnails from a protected folder such as Desktop or Documents, macOS may ask for access. Choose **Allow** to see previews from that folder. The prompt can return after a rebuild.

## Using the shelf

1. Start dragging a file in Finder. Shake the pointer horizontally, or press **Control + Option + Space** to open the shelf.
2. Drop the file on the shelf. Add more files or folders from other locations.
3. Switch to the destination app. Hover over the shelf and drag the stack into a Finder folder, a message, or a file upload field.

| To | Action |
| --- | --- |
| Show or hide the shelf | Press **⌃⌥Space**. You can also choose **Open Shelf** from the menu bar to show it. |
| Keep the shelf open after dropping the stack | Hold **Shift** as you release the stack. |
| Copy files in Finder | Hold **Option** while dropping. Otherwise Finder applies its usual move or copy rules. |
| Drag one file | Click the list button beside the item count, then drag a thumbnail or filename. |
| Remove an item or empty the shelf | In the list, click **×** beside a file or click **Clear**. |

**What happens to my files?** Eddy holds file paths in memory. Clearing the shelf leaves the originals alone. A successful stack drop normally clears and closes the shelf. Cancelling a drag keeps the items. If you keep the shelf open, copied files stay on it and files moved out of their original location drop off or appear as missing.

Close and reopen the panel to pick up where you left off. Quitting Eddy or reinstalling it discards the shelf.

## Update or uninstall

To update, finish any pending drops, then run `git pull --ff-only` and `scripts/install.sh` from the cloned repository.

To uninstall, choose **Quit Eddy** from the menu bar and move `/Applications/Eddy.app` to the Trash.

## Development

Eddy uses SwiftUI and AppKit. To try a debug build without replacing the installed app, quit any running copy first so the keyboard shortcut is available.

```sh
scripts/build-app.sh
open Eddy.app
```

Run the Swift Testing suite in its own build directory.

```sh
swift test --scratch-path .build/test
```

See the [design notes](docs/mvp/v1/plan.md), [manual checks](docs/mvp/v1/implementation-steps.md), and [backlog](docs/backlogs/backlogs.md).
