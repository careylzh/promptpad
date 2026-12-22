# Single document, stored as one local UTF-8 file

**Decision (2026-05-15, PRD US-003):** PromptPad edits exactly one live document, stored at
`~/Library/Application Support/PromptPad/prompt.txt`, written atomically on every change.

## Context
The product is "a quieter Notepad": one window, no tabs, no file browser
(`tasks/prd-promptpad-macos-app.md`). Persistence must be invisible and survive relaunch.

## Options
| Option | Verdict |
|---|---|
| **One UTF-8 text file, atomic write** (chosen) | No dependencies, human-readable, trivially backed up, testable behind the `EditorPersistence` protocol. |
| SwiftData / Core Data | Overkill for one string; opaque store. |
| `DocumentGroup` multi-document app | Contradicts the one-window, no-file-browser product goal. |
| iCloud / sync | Out of scope; would add conflict handling. |

## Consequences
- Every keystroke writes synchronously (KNOWN_ISSUES #1, #2).
- Import replaces the live document; export copies it elsewhere without moving it.
- Anything new that stores text (e.g. stashed notes) lives beside `prompt.txt` as plain
  files, behind a protocol so tests stay in memory.
