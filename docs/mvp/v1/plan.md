# Eddy (macOS) — Design & Plan for MVP v1

## 1. Product goal
Build **Eddy**, a macOS **Floating Drop Zone** (a temporary floating shelf) that collects files, folders, images, links and text snippets from many sources (Finder, browsers, other apps) in one place, then lets the user drag them all out to a destination folder or another app in a single move.

- **Example flow:** Pick a few images on the Desktop, a PDF in Downloads and documents in a project folder → drop them on the shelf → navigate to the destination folder or open Mail/Slack → drag everything out at once.
- **Reference model:** Dropover. Each gathering is a temporary shelf; once everything is dragged out, the shelf closes.
- **MVP v1 covers only files and folders that already exist on disk**, to validate the core loop (gather → drag everything out at once) first. Everything else lives in [`backlogs.md`](../../backlogs/backlogs.md). Build order: [`implementation-steps.md`](implementation-steps.md).

---

## 2. Recommended tech stack
- **Native macOS: SwiftUI + AppKit** (no Electron, Tauri or Flutter).
- **Why:**
  - Cross-app drag and drop and system window management depend heavily on macOS event/window APIs.
  - Small app (a few MB), close to `0% CPU` while idle.
  - Easy Finder-style Quick Look integration (backlog).
- **Responsibilities:**
  - **AppKit:** `NSPanel` (floating window that does not steal focus), `NSEvent` (global mouse monitoring), and an `NSView` container for the shelf content that handles both drop-in (`NSDraggingDestination`) and drag-out (`NSDraggingSource`). SwiftUI `.onDrag`/`.draggable` can only drag one item, so they are not used for dragging.
  - **SwiftUI:** Stack/list UI and buttons, embedded in the AppKit container via `NSHostingView`.
  - **Global hotkey:** Carbon `RegisterEventHotKey` directly (~40 lines, needs no permission). The MVP hotkey is fixed, so no dependency is needed; the `KeyboardShortcuts` package (Sindre Sorhus) is worth adding only with the Settings shortcut recorder (backlog).

---

## 3. Four core technical problems

| Problem | macOS APIs | Implementation notes |
| :--- | :--- | :--- |
| **1. Floating window that does not steal focus** | `NSPanel` with `.nonactivatingPanel` style, `level = .floating` | Set `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]` so the shelf follows across Spaces and works over full-screen apps. |
| **2. Natural ways to summon the shelf** | `NSEvent.addGlobalMonitorForEvents` (watching `.leftMouseDragged`), Carbon `RegisterEventHotKey` | **Shake the pointer** while dragging (3–4 velocity direction reversals within ~0.5s → show the shelf next to the pointer), with a sensitivity threshold fixed in code. **Global hotkey** fixed to `⌃⌥Space` (chosen in Step 2; `⌥ + Space` avoided because it conflicts with Raycast/ChatGPT). **Confirmed by Step 1 spike:** a global monitor receives `.leftMouseDragged` during a Finder file drag with **no Accessibility permission and no prompt**; a file drag is recognized by the drag pasteboard `changeCount` changing after mouse down (see `implementation-steps.md` → Findings → Step 1). |
| **3. Accepting dropped data** | `NSDraggingDestination`, `NSPasteboard` | The MVP accepts only files/folders (`fileURL`). Links, web images and text snippets are in [`backlogs.md`](../../backlogs/backlogs.md). |
| **4. Dragging everything out at once** | `NSDraggingSource`, `NSDraggingSession` | Build an array of `NSDraggingItem` when dragging one or more items. `sourceOperationMaskFor` returns `[.copy, .move, .generic]` so Finder applies its standard rules: same volume → move, different volume → copy, `⌥` forces copy, `⌘` forces move. The app **never** deletes original files or moves them to the Trash on its own. |

---

## 4. Data management & shelf lifecycle (MVP)
- **File references:** Never duplicate original files. Each item keeps the file's `URL` in memory, plus a thumbnail. If a file is renamed/moved/deleted while on the shelf → the item shows it as missing.
- **Nothing is written to disk, no temp files.** Quitting the app discards the shelf. Files are unaffected: they stay in their original location (if copied) or in the destination folder (if moved).
- **One shelf open at a time.** Dropping more items while a shelf is open → they are added to that shelf.
- **After dragging out:** Use `operation` in `draggingSession(_:endedAt:operation:)` only in the safe direction: `.none` (drag cancelled, or dropped where nothing accepts it) → keep the shelf open with all items. Never use it to decide that a file was moved (some destination apps report the wrong value).
  - Dragging **the whole Stack** out → the shelf closes for good. Holding `Shift` while dragging → the shelf stays open.
  - Dragging **one item** from the detail list → the shelf stays open. If Finder moved the item, remove it from the shelf; if copied, keep it. Detection (Step 6 spike): check whether the file still exists at its original path ~0.5 s after the drag ends; a Finder move on the same volume is a rename and is already done when the drag ends. Moves that finish later (other volume, name-conflict dialog) are caught by the missing-file indicator (Step 8).

---

## 5. MVP v1 scope

1. Menu Bar icon (menu: open shelf, Quit) + a fixed global hotkey to show/hide the shelf.
2. Compact floating shelf window (small until hovered, then full size — Step 12) that does not steal focus and appears on every Space and over full-screen apps. Accepts only files and folders already on disk (including images from Finder), showing thumbnail and file name.
3. **Shake the pointer while dragging** to show the shelf right next to the pointer.
4. The main UI is a **Stack**: dragging the Stack = dragging everything. A button opens the **detail list** for dragging single items.
5. Drag-out follows Finder's Move/Copy rules (`⌥` copy, `⌘` move); `Shift` keeps the shelf open.
6. Remove single items or clear the whole shelf.

Remaining features (Quick Look, storage & history, Settings, links/web images/text...) are in [`backlogs.md`](../../backlogs/backlogs.md).

---

## 6. Time estimate for MVP v1
- **Total hands-on time (code & test):** ~**19 – 32 hours** (sum of the phases below).
  - Focused full-time: **2.5 – 4 working days**.
  - After hours (2–3 hours/day): **1 – 2.5 weeks**.
  - If new to AppKit: add about 50%.

### Spikes
Goal: confirm the riskiest assumptions before building on them. Each spike is scheduled right before the step that depends on it (see [`implementation-steps.md`](implementation-steps.md)).
1. Does a global `.leftMouseDragged` monitor receive events while a file is being dragged from Finder, **without Accessibility permission**? → **Yes** (Step 1).
2. Does a panel that appears **mid-drag** accept the drop? → **Yes** (Step 3).
3. Does dragging multiple items out to Finder, Mail and Slack work, and does Finder apply move/copy correctly?
4. After dragging one item out, how do we detect whether it was moved or copied? → **File no longer at its original path** (Step 6).

### Breakdown by phase
Rough breakdown by area. The actual build order (spikes interleaved, shake after the core loop) is defined in [`implementation-steps.md`](implementation-steps.md).

| Phase | Work | Estimate | Likely time sinks |
| :--- | :--- | :---: | :--- |
| **0. Spikes** | The 4 points above; throwaway code. | 2 – 3h | If point 1 fails → switch to the fallback (section 3, problem 2). |
| **1. App shell & floating window** | Menu Bar icon (`LSUIElement`), non-activating `NSPanel`, floating over every Space/full-screen app, global hotkey (Carbon). | 3 – 5h | Clamping the window position so it does not overflow edges on multi-monitor setups. |
| **2. Shake detection** | Global `.leftMouseDragged` monitoring, velocity reversal detection, settling the sensitivity threshold. | 3 – 5h | Avoiding false positives (telling a file drag apart from text selection or window dragging; check `NSPasteboard(name: .drag).changeCount`). |
| **3. Drop-in** | `NSView` container as `NSDraggingDestination`, accepting only `fileURL`, generating thumbnails (`QLThumbnailGenerator`). | 3 – 5h | Filtering the right data types, ignoring non-file items. |
| **4. shelf UI & drag-out** | Stack + detail list (SwiftUI), drag one/all (`NSDraggingSource`), Move/Copy rules, `Shift` to keep open, removing items. | 4 – 7h | Bridging SwiftUI with the AppKit container for dragging. |
| **5. Cross-app testing & packaging** | Test drag and drop with Finder, Chrome, Safari, Mail, Slack, Notes; build the `.app` / signing & notarization if distributed. | 4 – 7h | Each destination app (Slack, Mail, Notes...) accepts data differently. |

### Two time sinks to watch
1. The drag-and-drop compatibility matrix between macOS apps (especially dragging files out to Slack/Mail/browsers).
2. Tuning shake sensitivity for trackpads and external mice.
