# CLAUDE.md — working notes for Claude Code

Agent-facing conventions for this repo. Human overview → `README.md`; current state → `HANDOFF.md`;
open work → `TODO.md`; dated history → `CHANGELOG.md`; known debt → `KNOWN_ISSUES.md`;
rulings → `docs/decisions/`. This file does not duplicate them.

## What this is
PromptPad: a minimal, single-document Markdown prompt editor — **a macOS 14+ app first**
(SwiftUI + AppKit `NSTextView`, shipped as an ad-hoc-signed `.app` in a DMG). An iOS 17 compile
path exists behind `#if os(iOS)` but is secondary: never trade Mac behaviour for it.
SwiftPM only — no Xcode project, no third-party dependencies (`Package.swift`, swift-tools 6.0).
- `Sources/PromptPadCore/` — all testable logic: persistence (`EditorPersistence.swift`), the editor
  model + import/export + Cmd+B bold (`PromptEditorModel.swift`), the Markdown preview parser
  (`MarkdownPreviewContent.swift`), style tokens.
  `NoteStash.swift` keeps earlier pages as dated `.md` files in `…/PromptPad/Stash/` (empty page on
  every launch, dustbin, restore) — never deletes user text.
- `Sources/PromptPad/` — thin SwiftUI/AppKit shell: `PromptPadApp.swift` (entry, model wiring,
  smoke fixtures, import/export UI), `PromptEditorView.swift`, `StructuredMarkdownPreviewView.swift`.
- `Tests/PromptPadCoreTests/` — XCTest. Product spec: `tasks/prd-promptpad-macos-app.md`.

## Verify — one command
```bash
scripts/verify.sh          # macOS build + tests: the gate for EVERY change
scripts/verify.sh --app    # + build, sign and validate dist/PromptPad.app (what CI runs)
scripts/verify.sh --ios    # + iOS compile (optional; only when touching #if os(iOS) code)
```
One line per step; full logs in `.build/verify/<step>.log` — open a log only when its step FAILs.
- **`swift test` ends with "Test run with 0 tests … passed"** — that is swift-testing's empty
  run, NOT the result. The XCTest line `Executed N tests, with 0 failures` is the real count
  (verify.sh prints it). Baseline: 78 tests (2026-12-22); a drop means tests were lost.
- `--disable-sandbox` + repo-local `CLANG_MODULE_CACHE_PATH` avoid sandbox cache-write failures;
  verify.sh and the build scripts already set both.
- Check the real exit code (`…; echo EXIT=$?`), never a piped `tail`'s.
- Run `--app` when touching `Sources/PromptPad/`, `scripts/` or `Assets/` — the shipped artifact is
  the `.app`, and `swift run` alone does not exercise bundle resources, Info.plist or signing.
- Keep AppKit imports behind `#if os(macOS)` so the iOS path still compiles; if a Mac feature has no
  sensible iOS equivalent, give iOS a no-op rather than weakening the Mac version.

## macOS engineering notes
- The app is a bare SwiftPM executable wrapped by `scripts/build-app.sh` (Info.plist is generated
  there; `LSMinimumSystemVersion` 14.0). Bundle resources (icons, sounds) must be copied by that
  script into `Contents/Resources` — SwiftPM `resources:` are not wired up.
- Not sandboxed, not notarized. Storage is `~/Library/Application Support/PromptPad/`.
- To see the real app: `scripts/build-app.sh && open dist/PromptPad.app` (or `swift run` with a
  smoke flag), then screenshot with computer-use. Quit it afterwards by its pid.
- Prefer SwiftUI; drop to AppKit (`NSViewRepresentable`, `NSSound`, `NSWorkspace`) only where SwiftUI
  can't do it — the editor is already an `NSTextView` (`PromptEditorView.swift`).
- SF Symbols and `symbolEffect` are available (macOS 14). Respect
  `accessibilityReduceMotion` for any decorative animation.

## Visual check — smoke fixtures (UI is not covered by tests)
```bash
swift run PromptPad --markdown-preview-smoke   # every supported syntax, opened in Preview
swift run PromptPad --line-break-smoke         # blank-line / hard-break / divider cases
# add --smoke-edit-mode to open either fixture in Edit mode (editor column, line shading, navbar)
swift run PromptPad --empty-page-smoke         # empty page in Edit mode (centred prompt, cursor)
```
Both load a fixture through `TransientEditorPersistence` — they never read or write the real
document. Screenshot the window (computer-use) to verify rendering; **a green test run does not
prove the preview looks right.** Add new preview syntax to `markdownPreviewSmokeFixture`.

## Invariants — do not break
- **Never launch the app without a smoke flag in automation.** A plain launch autosaves to the
  user's real document, `~/Library/Application Support/PromptPad/prompt.txt`, on every keystroke.
  A plain launch also moves the previous page into `…/PromptPad/Stash/`.
  Tests use in-memory persistence / `InMemoryNoteStash`; never point a test at the real paths.
- **User text is never deleted** — clearing means stashing; restoring stashes the current page first.
- **Logic lives in PromptPadCore, with a test.** Views render; they do not parse Markdown, transform
  text, or touch files. A behaviour that can't be tested from Core is a design smell — say so.
- **Raw text is sacred.** The editor stores exactly what was typed; preview parsing is read-only and
  must never rewrite the source (no normalising whitespace, line endings, or Markdown on save).
- **Persistence stays atomic UTF-8 single-file** (`FileEditorPersistence`, `write(atomically: true, encoding: .utf8)`). See
  `docs/decisions/2026-05-15-single-document-local-file.md` before changing storage.
- **No third-party dependencies** without a decision record.
- **The version comes only from `VERSION`** (read by `scripts/build-app.sh`); bump it via the
  `release-steward` agent, never by editing the plist template.

## Conventions
- **TODO.md is the work queue.** Close an item by ticking it and appending
  `Done: <what changed>; \`swift test\` passed.` — only for behaviour actually verified.
  Visual items need a smoke screenshot, not just a green build.
- **Commits**: one behaviour per commit, imperative subject (`Render Markdown blockquotes`,
  `Verify task list rendering`). Path-scoped `git add`, never `-A` (`.DS_Store`, `dist/` stray).
- **Tests**: one focused `test…` per behaviour, asserting on parsed blocks / attributed runs.
  Markdown tests currently live in `EditorPersistenceTests.swift` (KNOWN_ISSUES #3) — new preview
  tests go in `MarkdownPreviewTests.swift` once split; until then keep them grouped there.
- Scratch files, harnesses and screenshots go in the session scratchpad, never the repo.
- Update `HANDOFF.md` when the state changes; add a `CHANGELOG.md` line per user-visible change.

## Token budget — read narrowly
- Start from this file + `HANDOFF.md`; open source files only for the area being changed.
- **Do not read** `.ralph-tui/` (archived autonomous-run logs), `tasks/prd.json` (machine copy of the
  PRD), `LICENSE`, `Assets/`, `dist/`, `.build/`.
- The largest files are `MarkdownPreviewContent.swift` (~400 lines) and the test file (~430);
  `grep -n` for the function first, then read a range.
- Prefer `scripts/verify.sh` over raw `swift test` output (hundreds of lines).

## Agents (`.claude/agents/`)
- `markdown-steward` — owns the preview parser/renderer; use for any Markdown syntax work.
- `qa-inspector` — before committing a fix or cutting a release: does the evidence support it?
- `release-steward` — version bump, CHANGELOG, tag, DMG.
- `repo-butler` — tidy stray files and stale docs (proposes, conservative).
Review subagent output with `scripts/verify.sh` (and a smoke screenshot for UI) before trusting it.
