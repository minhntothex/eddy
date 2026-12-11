# Eddy (macOS) — Backlog

Features not yet in any plan. Unversioned; pick from here when writing a new plan (`docs/mvp/v<number>/plan.md`).

- **Quick Look (`Space`):** Override `canBecomeKey` → `true` so the panel receives key events without activating the app; combining `QLPreviewPanel` with `.nonactivatingPanel` and the AppKit responder chain is a likely time sink.
- **Storage & history:**
  - Each item stores **bookmark data** (`URL.bookmarkData()`) instead of a `URL`: the file is still found after being renamed/moved; if it cannot be resolved → dim the item and show a light warning. If distributed via the Mac App Store (sandbox) → use security-scoped bookmarks.
  - Each shelf is a JSON file in `Application Support/<bundle-id>/`.
  - Dragging the whole Stack out → the shelf goes into history instead of being discarded. Keep the **10** most recent shelves, reopenable from the Menu Bar menu; when an 11th pushes one out, delete its JSON file.
- **Settings:** customizable hotkey (the `KeyboardShortcuts` recorder), shake sensitivity slider, **"Always copy"** (`sourceOperationMaskFor` returns only `.copy`).
- **Pinned shelves:** A pinned shelf lives in the Menu Bar and is never pushed out of history.
- **Multiple independent shelves:** Open 2–3 small shelf windows at once, one per context (e.g. client documents, design images).
- **Exclude apps from shake detection** (e.g. design apps where users often shake while dragging).
- **Accept links, web images and text snippets** (images dragged from browsers/Photos/screenshot thumbnails, web links, text snippets):
  - A web image arrives as a *File Promise* or raw image data (`TIFF`/`PNG`) with no file on disk yet → receive it via `NSFilePromiseReceiver`, write the file into the shelf's folder in `Application Support`, then treat it like a regular file. The app cleans these files up when the shelf is deleted.
  - Links and text stay as URL/string in the shelf; on drag-out, put both the URL/string and a `.webloc`/`.txt` file on the pasteboard.
- **Quick Actions on the shelf before dragging out:**
  - Zip the current files into one `.zip` for email.
  - Optimize/convert images (`HEIC/PNG` → `JPG/WebP`) in one click before dragging to the web/chat.
  - Strip image metadata (EXIF/GPS) before sharing.

**Note:** Dropover already has shake-to-open, zipping and image conversion. If this will be distributed, it needs its own differentiator; for personal use that does not matter.

## From MVP v1 implementation
- **Fewer privacy prompts:** thumbnails read file contents, so macOS asks once per protected folder (Desktop, Documents, Downloads), and ad-hoc dev builds re-ask after every rebuild. Options: a stable self-signed signing identity for dev builds; App Sandbox, where dropped files carry a read extension and no prompt appears (larger change). See `docs/mvp/v1/implementation-steps.md` → Findings → Step 5.
