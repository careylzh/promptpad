# Changelog

User-visible changes, newest first. Version source: `VERSION`. Release process:
`.claude/agents/release-steward.md`. No tags yet; the app builds as `0.1.0`.

## [Unreleased]

### 2026-12-22
- **Empty-page prompt:** "What's on your mind right now?" in very light grey Georgia, centred, while
  the page is empty in Edit mode; fades away on the first keystroke.
- **Icon-only navbar:** Stashed, Import, Export and the Edit (pencil) / Preview (eye) switch are
  larger SF Symbols without words; titles remain as tooltips and VoiceOver labels.
- **Pulsing bar cursor:** the system caret is replaced by a thick (3 pt) grey bar that fades out
  and back every 2 s; solid right after it moves, steady with Reduce Motion, hidden when the
  window is inactive or text is selected.
- **Poetry column:** text (editor and preview) sits in a centred column half the window wide.
- **Bullets:** typing "-" then space at the start of a line turns the dash into "‣" (⌘Z undoes it).
- **Navbar** controls drawn in SwiftUI (were AppKit styles that ignore fonts/sizes). Fixed the
  Export menu stretching across the bar.
- **Line spacing** +10% (line pitch 33 → 36.3 pt).
- **Current-line focus:** editor text is light grey; the line holding the cursor (or every line a
  selection touches) is a darker grey. Display-only colouring; the stored text is unchanged.
- **Clean slate on every launch:** the previous page is stashed (dated `.md` in
  `~/Library/Application Support/PromptPad/Stash/`) and the editor opens empty. New "Stashed" menu
  restores any earlier page or shows the folder in Finder.
- **Dustbin** (bottom-right): clears the page into the stash with a crumple animation, Finder's
  empty-trash sound and a bouncing full bin.
- Agent workflow: `CLAUDE.md`, `HANDOFF.md`, `KNOWN_ISSUES.md`, `docs/decisions/`, four project
  agents, `scripts/verify.sh` one-shot gate, CI, and a `VERSION` file read by `build-app.sh`
  (`CFBundleVersion` is now the commit count).

### 2026-06-30
- Preview preserves source line breaks; Markdown preview smoke fixtures
  (`--markdown-preview-smoke`, `--line-break-smoke`).
- App icon bundled as native ICNS.
- Full Markdown preview: emphasis, strikethrough, headings, inline + fenced code, blockquotes,
  ordered / unordered / nested / task lists, links, autolinks, images, rules, escapes, hard
  breaks, pipe tables; blank line → spacer, two blank lines → divider.
- `scripts/build-app.sh` (ad-hoc-signed `dist/PromptPad.app`) and `scripts/package-dmg.sh`, both
  self-validating.

### 2026-05-15
- Initial app from the PRD (US-001…US-010): single-window SwiftUI shell, reusable
  `PromptPadCore`, single local document with autosave, NSTextView editor, Cmd+B bold,
  Edit/Preview modes, `.md`/`.txt` import and export, DMG packaging.
