# Known Issues

Known limitations and technical debt. Each item cites the code verified at time of writing.
Remove an item only with evidence that it is fixed (test name or commit).

## 1. Autosave is synchronous and un-debounced
Every change to `editor.text` writes the whole file immediately
(`Sources/PromptPad/PromptPadApp.swift`, `FileEditorPersistence.saveText`).
**Impact:** fine for prompt-sized text; large documents will stutter while typing.
**Direction:** debounce in Core (testable with an injected clock), flush on quit
(`NSApplication.willTerminateNotification`).

## 2. Autosave errors are silently discarded
Autosave uses `try?`, so a failed write (disk full, permissions) is invisible to the user.
**Direction:** surface a non-modal error state from the model; keep the text in memory.

## 3. Markdown tests live in `EditorPersistenceTests.swift`
~40 preview tests sit in a file named for persistence, so coverage is hard to find.
**Direction:** split into `MarkdownPreviewTests.swift` (pure move, test count must not change).

## 4. App is ad-hoc signed, not notarized
`scripts/build-app.sh` applies a local signature only; Gatekeeper warns on other Macs
(README.txt documents control-click → Open). Needs a Developer ID to fix.

## 5. Preview UI has no automated coverage
Rendering is verified by `--markdown-preview-smoke` / `--line-break-smoke` screenshots only.
