# Eddy MVP v1 — Implementation Steps

Step-by-step build order for [MVP v1](plan.md). Design details live in `plan.md`; this file only defines **order**, **scope per step** and **when a step is done**.

## Status

| Step | Title | Estimate | Status | Date |
| :--- | :--- | :---: | :--- | :--- |
| 0 | Project skeleton & menu bar icon | 1 – 1.5h | done | 2026-12-11 |
| 1 | Spike: global mouse monitor during a Finder drag | 0.5 – 1h | done | 2026-12-11 |
| 2 | Floating panel & global hotkey | 2 – 3h | done | 2026-12-11 |
| 3 | Drop files in | 2 – 3h | done | 2026-12-11 |
| 4 | Drag everything out — **core loop works** | 2 – 3h | done | 2026-12-11 |
| 5 | Thumbnails & Stack UI | 2 – 4h | done | 2026-12-11 |
| 6 | Spike: detect move vs copy after a single-item drag | 0.5 – 1h | done | 2026-12-11 |
| 7 | Detail list, single-item drag, remove & clear | 2 – 3h | done | 2026-12-11 |
| 8 | Missing-file indicator | 0.5 – 1h | done | 2026-12-11 |
| 9 | Shake to open | 3 – 5h | done | 2026-12-12 |
| 10 | Cross-app test matrix | 2 – 3h | done | 2026-12-12 |
| 11 | Packaging | 1 – 3h | done | 2026-12-12 |
| 12 | Compact shelf, expands on hover (added after v1) | 1 – 2h | review | |
| | **Total** | **~20 – 34h** | | |

Status values: `todo`, `in progress`, `review` (built, waiting for your manual checks), `done`.

## How we work
- Steps 0–8: one step at a time; a step started only after the previous one was `done`.
- From Step 9 on, steps are built back to back. Each is committed when it reaches `review`; the manual checks of all of them run together at the end of the phase, and fixes land as follow-up commits.
- Every step ends with the app **building and running** (`scripts/build-app.sh`, `swift test --scratch-path .build/test`). Both use their own scratch path because the editor also builds into `.build` (Findings → Step 2).
- Each "Done when" is split in two:
  - **Automated:** checks Claude runs (build, unit tests, app launches).
  - **Manual:** checks you run by hand. Claude cannot drag between apps, so every drag-and-drop check is manual.
- A step moves to `done` when both lists pass. Spike results and surprises go into [Findings](#findings); if one changes the design, `plan.md` is updated in the same step.

## Toolchain
This machine has **Command Line Tools only** (Swift 6.0.3, macOS 14.8.1, no Xcode). So the project is a **Swift Package**, not an Xcode project:
- `swift build` / `swift test` (Swift Testing is available; XCTest is not).
- `scripts/build-app.sh` builds into its own scratch path (`.build/app`, see Findings → Step 2) and wraps the built binary into `Eddy.app` with an `Info.plist` (`LSUIElement = YES`) and signs it ad-hoc (`codesign -s -`).
- Ad-hoc signatures change on every build, so any macOS permission granted to the app would reset after each rebuild. The design avoids permissions, so this should not matter; if Step 1 shows a permission is needed, revisit this.
- Installing Xcode later is optional and does not change the code.

## Initial code layout
A starting guess; files appear only in the step that needs them.

```
Package.swift                    executable target "Eddy" + test target, macOS 13+
Support/Info.plist               LSUIElement, bundle id
scripts/build-app.sh             swift build → Eddy.app → ad-hoc sign
Sources/Eddy/
  EddyApp.swift                  @main, MenuBarExtra
  ShelfPanel.swift               NSPanel subclass, show/hide/position
  HotKey.swift                   Carbon RegisterEventHotKey wrapper
  ShelfStore.swift               ShelfItem + observable store
  ShelfContainerView.swift       AppKit NSView: drop-in + drag-out
  ShelfContentView.swift         SwiftUI Stack / detail list
  ShakeDetector.swift            pure shake logic (unit tested)
  DragMonitor.swift              global mouse monitor → ShakeDetector
Tests/EddyTests/
  ShakeDetectorTests.swift
```

**Hotkey choice:** The MVP hotkey is fixed, so it uses Carbon `RegisterEventHotKey` directly (~40 lines, no permission). The `KeyboardShortcuts` package is only worth adding together with the Settings shortcut recorder (backlog).

---

## Step 0 — Project skeleton & menu bar icon
**Goal:** An empty app that runs from the menu bar.

**Tasks**
- `git init`, `.gitignore` (`.build/`, `Eddy.app`, `.DS_Store`).
- `Package.swift`: executable target `Eddy`, test target `EddyTests`, platform macOS 13 (needed for `MenuBarExtra`).
- `EddyApp.swift`: SwiftUI `App` with a `MenuBarExtra` containing "Open Shelf" (disabled for now) and "Quit".
- `Support/Info.plist` with `LSUIElement = YES` and a bundle id.
- `scripts/build-app.sh`: build, assemble `Eddy.app`, ad-hoc sign.
- One placeholder test so `swift test` runs.

**Done when**
- Automated: `swift build` and `swift test` pass; `scripts/build-app.sh` produces `Eddy.app`.
- Manual: `open Eddy.app` shows a menu bar icon, **no Dock icon**; "Quit" exits.

## Step 1 — Spike: global mouse monitor during a Finder drag
**Goal:** Answer plan spike 1: does `NSEvent.addGlobalMonitorForEvents(matching: .leftMouseDragged)` receive events while a file is dragged from Finder, **without** Accessibility permission?

**Tasks**
- Temporary code: log `.leftMouseDown` / `.leftMouseDragged` counts and `NSPasteboard(name: .drag).changeCount` to the console.
- If events do not arrive: try the fallback (timer polling `NSEvent.mouseLocation` + drag pasteboard `changeCount`).
- Record the answer in Findings, then delete the temporary code.

**Done when**
- Automated: app still builds and runs.
- Manual: you drag a file in Finder while watching the log (Claude gives the exact command), and confirm whether events arrive and whether macOS asked for any permission.

## Step 2 — Floating panel & global hotkey
**Goal:** A hotkey shows/hides an empty floating panel that never steals focus (plan §3, problem 1).

**Tasks**
- `ShelfPanel`: `NSPanel` with `.nonactivatingPanel`, `level = .floating`, `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]`.
- Show next to the pointer, clamped to the `visibleFrame` of the screen under the pointer.
- `HotKey`: Carbon hotkey toggling the panel. Claude proposes a default at the start of the step for you to confirm (not `⌥ Space`).
- Enable "Open Shelf" in the menu.

**Done when**
- Automated: builds and runs.
- Manual:
  - Hotkey toggles the panel; menu "Open Shelf" works.
  - While typing in TextEdit, showing the panel does **not** take focus (typing continues in TextEdit).
  - Panel appears over a full-screen app and on another Space.
  - Near a screen edge / on a second monitor the panel stays fully on screen.

## Step 3 — Drop files in
**Goal:** Files and folders dropped on the panel appear in a plain list of names (plan §3, problem 3).

**Tasks**
- `ShelfStore` with `ShelfItem` (id, `URL`); ignore duplicates of the same URL.
- `ShelfContainerView` (`NSView`) registers for `.fileURL`; reads with `.urlReadingFileURLsOnly`; refuses drags with no file URLs. A drag mixing files and other data accepts only the files.
- SwiftUI list of file names inside the container via `NSHostingView`.

**Done when**
- Automated: builds and runs.
- Manual:
  - Drop 3 files + 1 folder from Finder → 4 names appear. Dropping the same file again adds nothing.
  - Dragging selected text from TextEdit over the panel → no drop highlight, nothing added.
  - Plan spike 2, checked as two separate things:
    - (a) Start a Finder drag, press the hotkey **during** the drag → does the panel appear?
    - (b) With the panel shown mid-drag, drop on it → are the files added?

## Step 4 — Drag everything out — core loop works
**Goal:** Drag all items out at once with Finder's Move/Copy rules (plan §3, problem 4; plan §4). After this step the core loop (gather → drag everything out) works.

**Tasks**
- First check: does the container receive `mouseDown`/`mouseDragged` with the `NSHostingView` subview on top? If not, use a small `NSViewRepresentable` drag handle for the whole-shelf drag instead (and reuse this approach in Step 7).
- `NSDraggingSource`: one `NSDraggingItem` per item (`NSURL` as pasteboard writer, file icon as drag image).
- `sourceOperationMask` returns `[.copy, .move, .generic]`.
- On `draggingSession(_:endedAt:operation:)`:
  - `operation == .none` (cancelled, or dropped where nothing accepts) → keep the shelf open with all items.
  - Otherwise → clear and close the shelf, unless `Shift` is held at the end of the drag.

**Done when**
- Automated: builds and runs.
- Manual:
  - Drag all to a Finder folder on the same volume → files are **moved**; shelf closes.
  - Same with `⌥` → files are **copied**.
  - Drag to another volume (USB/external disk) → copied.
  - Drag to a Mail compose window → all files attached.
  - Press `Esc` mid-drag → shelf stays open with all items.
  - Hold `Shift` while dropping → shelf stays open.

## Step 5 — Thumbnails & Stack UI
**Goal:** Replace the name list with the Stack UI (plan §5, item 4).

**Tasks**
- Thumbnails via `QLThumbnailGenerator`, async, with the `NSWorkspace` file icon as placeholder.
- Stack view: top ~3 thumbnails fanned out + item count badge. Dragging the Stack drags everything (Step 4 logic); drag image shows the stack.

**Done when**
- Automated: builds and runs.
- Manual:
  - Drop ~50 mixed files (images, PDFs, a large video, folders) → UI stays responsive; thumbnails fill in.
  - Dragging the Stack behaves exactly like Step 4.

## Step 6 — Spike: detect move vs copy after a single-item drag
**Goal:** Answer plan spike 4. After one item is dragged out, decide whether Finder moved it (remove from shelf) or copied it (keep), knowing Finder moves asynchronously after the drop.

**Tasks**
- Try: check whether the file still exists at its original path after a short delay; compare with a file-system watch (`DispatchSource` / `NSFilePresenter`) if the delay is unreliable.
- Record the chosen approach in Findings and in `plan.md` §4.

**Done when**
- Automated: builds and runs.
- Manual: drag one file to a folder (move), with `⌥` (copy) and to another volume (copy) → the logged decision is right each time, including a large file.

## Step 7 — Detail list, single-item drag, remove & clear
**Goal:** Plan §5, items 4 and 6.

**Tasks**
- Button on the Stack toggles the detail list.
- Each row: thumbnail, name, its own drag handle (single-item drag), remove button.
- "Clear all" action.
- After a single-item drag: shelf stays open; apply the Step 6 rule to remove moved items.

**Done when**
- Automated: builds and runs.
- Manual:
  - Drag one row to a Finder folder (move) → row disappears; others stay.
  - Same with `⌥` → row stays.
  - Remove one row; "Clear all" empties and closes the shelf. Original files untouched in both cases.

## Step 8 — Missing-file indicator
**Goal:** Plan §4: a file renamed/moved/deleted while on the shelf is shown as missing.

**Tasks**
- Check `fileExists` when the panel is shown and before a drag starts.
- Dim missing items; exclude them from drag-out; they can still be removed.

**Done when**
- Automated: builds and runs.
- Manual: rename one shelved file in Finder, reopen the panel → that item is dimmed; dragging the Stack moves only the other files.

## Step 9 — Shake to open
**Goal:** Shaking the pointer while dragging a file shows the shelf next to the pointer (plan §3, problem 2), using the mechanism confirmed in Step 1.

**Tasks**
- `ShakeDetector`: pure logic, input = pointer position + timestamp, output = "shake detected". Counts direction reversals with a minimum distance per segment (ignore jitter); 3–4 reversals within ~0.5s → trigger; short cooldown.
- Unit tests feeding synthetic point sequences: a real shake triggers; slow back-and-forth, straight drags and tiny jitter do not.
- `DragMonitor`: global `.leftMouseDown` / `.leftMouseDragged` monitor; only feed the detector while a real drag is in progress (drag pasteboard `changeCount` changed since mouse down).
- Show the panel at the pointer (Step 2 positioning).

**Done when**
- Automated: `swift test` passes the `ShakeDetector` tests; builds and runs.
- Manual:
  - Shaking while dragging a Finder file opens the shelf in ≥ 9 of 10 tries, on trackpad and on a mouse.
  - Shaking while selecting text or while dragging a window → never opens.
  - Normal drags without shaking → never opens.
  - Tune the thresholds; final values go into Findings.

## Step 10 — Cross-app test matrix
**Goal:** Plan time sink 1: confirm drag-out works for real destinations.

**Tasks**
- Fill the matrix in Findings: drag one item and the whole Stack into Finder (same/other volume), Mail, Slack, Notes, a file upload field in Safari and in Chrome.
- Fix what is cheap; record the rest as known issues (or backlog items).

**Done when**
- Manual: every cell of the matrix is filled with pass / fail + note.

## Step 11 — Packaging
**Goal:** A `.app` you can keep in `/Applications`.

**Tasks**
- `scripts/build-app.sh` release build, version number in `Info.plist`.
- Personal use: ad-hoc signed `.app` copied to `/Applications` is enough.
- Distribution (only if you decide to distribute): Developer ID certificate (paid Apple Developer account), hardened runtime, `notarytool` + `stapler` (both available in Command Line Tools).

**Done when**
- Manual: `Eddy.app` launches from `/Applications`; the Step 4 core loop still works.

## Step 12 — Compact shelf, expands on hover
**Goal:** Added after v1 was done (your request, 2026-12-12): the shelf takes little room until the pointer hovers it, then grows to the full panel.

**Tasks**
- Compact panel (100 × 110 pt): a small Stack and the item count (a tray icon when empty). Nothing to click; files can still be dropped on it.
- Expanded panel (200 × 220 pt, the previous one): the Stack / list UI unchanged.
- An `NSTrackingArea` (`.activeAlways`, Eddy is never active) on the container: expand 0.15 s after the pointer enters, shrink 0.4 s after it leaves. Resize around the panel's center, kept on screen.
- Never shrink while a mouse button is held (a drag out of the shelf would lose its source view). Every show starts compact.
- Use the same hover delays when an accepted file drag enters or leaves. When the drag ends, schedule a shrink if the pointer is outside. If it is inside, reset the tracking area with `.assumeInside` so the next exit works even if AppKit skipped `mouseEntered`.

**Done when**
- Automated: resize-geometry unit tests pass; builds and runs.
- Manual:
  - Check the color ghost icon in Finder and its monochrome version in the menu bar in both light and dark mode.
  - The shelf opens compact (hotkey, menu, shake) with the color app icon and Eddy name above the tray or Stack. Check that the close button appears only while expanded.
  - Hover to expand, leave to shrink, then expand again and close with ×. Reopen and check that the compact header returns.
  - A pointer passing quickly over it does not expand it.
  - Drop files before the compact shelf expands. They appear once.
  - Drag a Finder file over the compact shelf and hold it there. The shelf expands after 0.15 s. Drop the file, keep the pointer still, then move outside. The file appears once and the shelf shrinks after 0.4 s.
  - Drag a file across the shelf in under 0.15 s. It stays compact.
  - Drag a file in, wait for expansion, then drag out and hold for a second. The shelf stays expanded until release or cancellation outside, then shrinks without adding the file.
  - Dragging the Stack / one row out of the expanded shelf still works, including dragging outside the panel.

---

## Findings
Spike answers, tuned values and the Step 10 matrix are recorded here as the steps are done.

### Step 0
- **Broken Command Line Tools install:** every `swift build` failed with `Invalid manifest … Undefined symbols … PackageDescription.Package.__allocating_init`. Cause: stale `*.private.swiftinterface` files (Feb 2024) left in `/Library/Developer/CommandLineTools/usr/lib/swift/pm/ManifestAPI/PackageDescription.swiftmodule/` next to the CLT 16.2 library. Fix: moved them to `/Library/Developer/CLT-stale-backup/` (needs `sudo`, run in Terminal.app). Reinstalling CLT also fixes it.
- `swift-tools-version:5.10` keeps the Swift 5 language mode on the Swift 6.0.3 compiler, avoiding strict-concurrency friction with AppKit callbacks.
- Swift Testing works with Command Line Tools only (`swift test`, Testing Library 102).
- Bundle id `app.eddy.Eddy` is a placeholder; change it before any distribution.
- First `swift build` takes ~2 minutes; incremental builds take seconds.

### Step 1 — global mouse monitor during a Finder drag
Probe: `NSEvent.addGlobalMonitorForEvents([.leftMouseDown, .leftMouseDragged, .leftMouseUp])` plus a 50 ms timer polling `NSEvent.mouseLocation`, `NSEvent.pressedMouseButtons` and `NSPasteboard(name: .drag).changeCount`. App run unsigned-by-identity (ad-hoc), `AXIsProcessTrusted() == false`.
- **Answer: yes.** The global monitor receives `.leftMouseDragged` continuously during a Finder file drag (667 events in ~13 s, **≈ 50 events/s**). **No permission prompt** appeared for any test (file drag, text selection, window drag). The polling fallback is not needed.
- **File drag vs other drags:** text selection and window dragging also produce `.leftMouseDragged`, but the drag pasteboard `changeCount` stays the same; a Finder file drag changes it, with `public.file-url` / `NSFilenamesPboardType` in its types.
- **Timing:** the `changeCount` changed ~0.15 s *after* the first dragged event. Step 9 must re-check `changeCount` on every dragged event, not only on the first one.
- **For Step 9:** dragging *already-selected* text also changes the drag pasteboard (not tested here). Require `public.file-url` in the drag pasteboard types before feeding the shake detector, since the MVP accepts only files.
- Window drags sometimes emit two `.leftMouseUp` events; harmless, but the monitor must tolerate it.
- At ~50 events/s a 0.5 s shake window holds ~25 samples — enough for reversal counting.

### Step 2 — floating panel & global hotkey
- **Hotkey:** `⌃⌥Space` (Carbon `RegisterEventHotKey`), confirmed by the user; toggles the panel. No permission needed.
- **Manual checks passed:** hotkey/menu toggle, focus stays in the frontmost app (typing continues in TextEdit), shown on other Spaces, stays on screen near edges and on secondary displays.
- **Intermittent bug, not reproduced (setup: 3 displays — DELL U2421HE, built-in, DELL U2419HC — separate Spaces):** once, with calibre full-screen on the DELL U2421HE and the pointer there, the panel was placed correctly (`x = 324`) but macOS moved it exactly `+1920` px onto the built-in display (`panel.screen` changed within 0.5 s). Just before, the panel had been shown over Chrome on a normal desktop. A follow-up experiment (17 shows over full-screen calibre, alternating normal desktop and full-screen, with both `[.canJoinAllSpaces, .fullScreenAuxiliary]` and `[.moveToActiveSpace, .fullScreenAuxiliary]`) never reproduced it.
  - **Decision:** keep `[.canJoinAllSpaces, .fullScreenAuxiliary]` (the shelf follows across Spaces, as planned).
  - **Fallback if it returns:** switch to `[.moveToActiveSpace, .fullScreenAuxiliary]` (each show moves the panel to the current Space) and make the hotkey bring a panel that is visible on another Space to the current one instead of hiding it. Ask what was done right before it happened.
- **Stale builds:** the editor's `sourcekit-lsp` also builds into `.build`, which made `swift build` skip changed sources (stale `.o`, missing `.o` link errors, an app running old code). `scripts/build-app.sh` now builds into its own scratch path `.build/app`. If `swift build`/`swift test` in `.build` look stale, run `swift package clean`.

### Step 3 — drop files in
- **Plan spike 2 answered:** (a) the `⌃⌥Space` Carbon hotkey fires while a Finder drag is in progress (mouse still held); (b) a panel shown mid-drag accepts the drop.
- `NSHostingView` is unregistered from dragged types so drops reach the AppKit container.
- The destination returns `.generic` (then `.link`, then `.copy`) so the cursor does not suggest copying; Finder does nothing to the dropped files.
- `ShelfContentView` lives in `ShelfContainerView.swift` for now (small); split it out when Step 5 grows it.

### Step 4 — drag everything out
- **Core loop works:** drop files in, drag them all out at once.
- `NSHostingView` swallows mouse events, so the drag starts from `DragHandle` (an `NSViewRepresentable` drag-source view) inside the SwiftUI content, not from the container. It overrides `mouseDownCanMoveWindow` so dragging it does not move the panel. Step 7 reuses it for rows.
- Manual checks passed: same-volume drag moves, `⌥` copies, Mail attaches all files, `Esc` keeps the shelf, `Shift` keeps it open.
- **Not tested:** drag to another volume (no external disk at hand) → covered by the Step 10 matrix.
- Throwaway test files live in `~/Desktop/eddy-test/{source,destination}`.
- Known limit until Step 5: the full-list drag handle may block scrolling a long list.

### Step 5 — thumbnails & Stack UI
- Stack of up to 3 fanned thumbnails (latest on top) + item count; only the Stack is the drag handle now, the rest of the panel moves the window. `ShelfContentView` moved to its own file.
- Thumbnails: `QLThumbnailGenerator` with `.thumbnail` representation, file icon as placeholder and as fallback (folders, unknown types). 49 mixed items (228 MB incl. a ~200 MB `.mov`) dropped at once: UI stayed responsive.
- **Privacy prompt (TCC):** generating thumbnails reads file contents, so macOS asks *"Eddy would like to access files in your Desktop folder"* (also once each for Documents and Downloads). Names/icons (Steps 3–4) did not trigger it. Denying it only drops thumbnails back to icons.
  - Ad-hoc signatures change on every build, so **dev builds re-ask after each rebuild**. A packaged build asks once.
  - Options (backlog): a stable self-signed signing identity for dev builds; or App Sandbox, where dropped files come with a read extension and no prompt (as Dropover does) — a larger change that affects later steps.
- Test set: `~/Desktop/eddy-test/mixed/` (49 items).

### Step 6 — detect move vs copy after a drag
Probe: on drag start, watch each dragged file with a `DispatchSource` file-system source (`O_EVTONLY`, events `.rename/.delete/.revoke`); on drag end, log the reported operation and poll `fileExists` at the original path at +0, 0.05, 0.1, 0.25, 0.5, 1, 2, 5 s. Seven single-file drags (small/large file, same volume, Finder and Mail):

| Drag | Reported operation | Rename event | Exists at original path |
| :--- | :--- | :--- | :--- |
| `test-1.txt` → `source/` | move | yes, at drag end | **false** from +0 s |
| `test-1.txt` → `destination/` with `⌥` | copy | no | true |
| `Sonoma Horizon.mov` (~200 MB) → `destination/` with `⌥` | copy | no | true |
| `Sonoma Horizon.mov` (extra attempt) | **move** | **no** | **true** for 5 s |
| `Sonoma Horizon.mov` (extra attempt) | copy | no | true |
| `Sonoma Horizon.mov` → `source/` | move | yes, at drag end | **false** from +0 s |
| `test-2.txt` → Mail compose | copy | no | true |

- **Answer:** a Finder move on the same volume is a `rename()`, already finished when `draggingSession(_:endedAt:operation:)` runs, even for a 200 MB file. Checking `fileExists` at the original path gives the right answer; the reported operation alone does not (one drag reported `move` while the file never left — probably dropped back into its own folder).
- **Decision for Step 7:** after a single-item drag, re-check the original path ~0.5 s after the drag ends; gone → remove the item, still there → keep it. No file descriptors or watchers.
- **Not covered:** moves that finish later — to another volume (copy, then delete when the copy completes) or after Finder's "replace?" dialog. Those items stay on the shelf and the Step 8 missing-file indicator dims them. If that proves annoying, the `DispatchSource` watcher above (it fired on rename) is the upgrade path.
- The probe code was removed.

### Step 7 — detail list, single-item drag, remove & clear
- The Stack has a list button; the list has a back-to-Stack button, an item count and **Clear** (removes all, closes the shelf). Each row: thumbnail + name (its own `DragHandle`, drags only that file) and ✕ (removes from the shelf, never touches the file).
- After a single-item drag the shelf stays open; 0.5 s later the item is removed only if its file left the original path (Step 6 rule, unit tested with an injected `fileExists`).
- `ShelfContainerView` now hosts any SwiftUI content; `ShelfPanelController` wires the callbacks.
- `swift test` in `.build` also ran stale code (9 tests reported after adding a 10th), so tests now run with `--scratch-path .build/test`.
- Manual checks passed: moved row disappears, copied row stays, ✕ and Clear leave files untouched, Stack still drags everything.
- **Fix (found during Step 7 review):** plain `.thumbnail` requests render a short text file as a blank white page (the Stack showed white squares once the Desktop privacy prompt was allowed). `request.iconMode = true` gives Finder-style decorated thumbnails (page curl + "TXT" label, photo border, PDF spine). Compared side by side by rendering both modes to PNG.

### Step 8 — missing-file indicator
- `ShelfStore.missing` holds the ids of items whose file is gone. It is refreshed when the panel is shown and before every drag (`availableURLs`), never by a watcher, so a rename while the panel is open shows up on the next show or drag.
- Missing items are dimmed (Stack and list), marked with ⚠️ in the list, counted in the header ("3 items · 1 missing"), left out of drags, and still removable with ✕.
- Closes the Step 4 gap: `⇧`-dragging the whole Stack keeps the shelf open, and 0.5 s later items whose file left (moved) are removed while copies stay — the Step 6 rule applied to every item.
- A successful drag of the whole Stack still clears the shelf, missing items included: they only point at a stale path.
- Manual checks passed: renamed file dimmed after reopen, Stack drag moved only the other files, ✕ removes a missing item, `⇧`+move of the Stack leaves the shelf open and empty.

### Step 10 — cross-app test matrix
Filled 2026-12-12 from the phase test (you reported every check as passing; no per-cell notes). Cell: `pass` / `fail` + note. "Item" = one row dragged from the list; "Stack" = the whole Stack (3 files: a `.txt`, an image, a `.mov`).

| Destination | Item | Stack | Note |
| :--- | :--- | :--- | :--- |
| Finder, same volume (move) | pass | pass | |
| Finder, same volume, `⌥` (copy) | pass | pass | |
| Finder, other volume (copy) | pass | pass | |
| Mail compose | pass | pass | |
| Slack message box | pass | pass | |
| Notes | pass | pass | |
| Safari file upload field | pass | pass | |
| Chrome file upload field | pass | pass | |

### Step 11 — packaging
- `scripts/install.sh` builds a release `Eddy.app` (`scripts/build-app.sh release`), quits any running Eddy (only one process can own the hotkey), replaces `/Applications/Eddy.app` and launches it. Version `1.0.0` (build `1`) in `Support/Info.plist`.
- Personal use only: ad-hoc signature, no notarization. Distribution (Developer ID, hardened runtime, `notarytool`) stays out of scope until you decide to distribute.
- Every install has a new ad-hoc signature, so macOS asks for Desktop/Documents access again the first time thumbnails are read (see the backlog item on fewer privacy prompts).
- Launch at login is not part of the MVP: add Eddy in System Settings → General → Login Items if wanted.

### Step 9 — shake to open
- `DragMonitor` feeds `ShakeDetector` only once the drag pasteboard `changeCount` has moved since mouse down **and** its types contain `public.file-url`; it re-checks on every dragged event until then (Step 1 timing). Text selection, window drags and dragged text never open the shelf.
- Original phase test used horizontal movement of 30 pt per segment and 3 reversals within 0.5 s.
- Sensitivity follow-up (review) counts movement from mouse down while waiting for file URLs. Try two short horizontal shakes immediately after starting a Finder drag. The shelf should open with 3 reversals of at least 24 pt within 0.6 s. Check that normal course corrections and text drags leave it closed. The cooldown remains 1 s.
- A shake also moves an already-open shelf next to the pointer; the hotkey and the menu leave it where it is.
- Phase test passed on trackpad and mouse.
