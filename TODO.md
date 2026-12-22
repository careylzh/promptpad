# TODO — open work queue

State → [HANDOFF.md](HANDOFF.md); history → [CHANGELOG.md](CHANGELOG.md). Close items per CLAUDE.md ▸ Conventions.

## Done
- [x] query how is persistence implemented now. Done: documented current local UTF-8 file storage, restore, autosave, import, and error-handling behavior.
- [x] double empty line in edit mode = line dash across the app in preview. Done: two blank lines render a divider; `swift test` passed.
- [x] support table syntax in preview. Done: pipe tables render as native grids; `swift test` passed.
- [x] add README.txt documenting steps to install this app, and local UTF-8 file persistence, launch restore, atomic autosave/import behavior, protocol-based architecture, and current synchronous un-debounced silent-error limitation. Done: installation and persistence behavior documented.
- [x] write a shell script to build and generate an unsigned .app. Done: `scripts/build-app.sh` produced a launchable ad-hoc-signed `dist/PromptPad.app` without a Developer ID certificate.
- [x] in the preview, add a line spacing before and after the line. Done: preview dividers now have explicit vertical padding.
- [x] single-line spacings should be reflected in the preview section. (i.e. when user presses enter it's effectively a new line, reflected as an empty line spacing in the preview.) Done: single blank lines render as explicit preview spacers.
* [x] markdown syntax visualisation in preview. Done: common inline and block syntax is parsed, rendered, covered by focused tests, and exercised by a non-persistent runtime smoke fixture.
    * [x] bold. Done: strong emphasis renders in Preview and is covered by a semantic renderer test.
    * [x] italic. Done: emphasis renders in Preview and is covered by a semantic renderer test.
    * [x] bold and italic combined. Done: combined strong emphasis is covered by a semantic renderer test.
    * [x] strikethrough. Done: strikethrough renders in Preview and is covered by a semantic renderer test.
    * [x] headings (levels 1–6). Done: headings render as explicit blocks with descending type sizes and parser coverage.
    * [x] inline code. Done: inline code renders in Preview and is covered by a semantic renderer test.
    * [x] fenced code blocks, including optional language identifiers. Done: fenced code renders in a monospaced panel with optional language labels and preserves blank lines.
    * [x] blockquotes. Done: contiguous quote lines render with a quote rail and italic content; parser coverage added.
    * [x] unordered lists. Done: unordered rows render with bullet markers and parser coverage.
    * [x] ordered lists. Done: ordered rows retain and render their source ordinals; parser coverage added.
    * [x] nested lists. Done: two-space and tab indentation produce nested list levels with visual indentation.
    * [x] task lists with checked and unchecked items. Done: task rows render distinct checked and unchecked symbols; parser coverage added.
    * [x] links (`[label](https://example.com)`). Done: link labels and destinations render through attributed Markdown with semantic coverage.
    * [x] images (`![alt text](https://example.com/image.png)`). Done: standalone image syntax renders asynchronously with alt-text fallback and parser coverage.
    * [x] automatic links (`<https://example.com>`). Done: automatic URL syntax produces a linked destination with semantic coverage.
    * [x] horizontal rules (`---`, `***`, or `___`). Done: standard rule markers, including spaced forms, render as padded dividers.
    * [x] escaped Markdown characters. Done: escaped punctuation renders literally without emphasis or link semantics; coverage added.
    * [x] hard line breaks. Done: two-space Markdown line breaks render as newlines with coverage.
* [x] add image icon to app. Done: the generated PromptPad icon is packaged as native ICNS sizes, bundled, and declared in `Info.plist` by the app build script.

## Open
- [x] stash old notes on open: start on a clean slate (changed 2026-12-22: every launch, not just each new day); earlier text is kept, not deleted, and can be reopened. Done: on every launch the previous page moves to `~/Library/Application Support/PromptPad/Stash/` on launch; the "Stashed" menu restores any note (swapping the current page into the stash) or shows the folder in Finder; `NoteStashTests` (13) and `swift test` passed. VISUAL CHECK PENDING.
- [x] dustbin button, bottom-right (SF Symbol, gray overlay): clears the editor with a cute classic-Mac/Win98-style animation; cleared text is stashed, not lost. Done: the page crumples into the corner, the bin plays Finder's empty-trash sound, turns full and bounces/wiggles (reduce-motion respected); `swift test` passed. VISUAL CHECK PENDING.
- [x] typed text in light grey, the cursor's line in a darker grey. Done: `EditorLineFocus` picks the source line(s) under the cursor/selection, shaded with TextKit 1 temporary attributes (display only); opacities in `PromptPadStyle`; `EditorLineFocusTests` (10) and `swift test` passed; seen on screen 2026-12-22.
- [x] centred poetry-style column (text starts/ends ~25% in). Done: `PromptPadStyle.editorHorizontalInset` applied on resize in editor and preview; tests + smoke screenshot (edit and preview) checked.
- [x] "-" + space at line start → "‣". Done: `BulletAutoformat` + `BulletAutoformatTests` (8); editor routes it through `insertText` so ⌘Z undoes it; `swift test` passed. Typing not observed on screen yet.
- [x] navbar words in the same font. Done, then superseded the same day by the icon-only navbar.
- [x] line spacing +10%. Done: 8 → 11.3 pt (pitch 33 → 36.3 pt), pinned by `testLinePitchIsTenPercentAboveOriginal`.
- [x] navbar: no words, bigger symbols. Done: `NavbarLabel` / `DisplayModeToggle` are icon-only at `navbarIconSize` 19 pt (pencil/eye for Edit/Preview) with tooltips + accessibility labels; smoke screenshot checked.
- [x] slow, pulsing, thick grey bar cursor. Done: `MarkdownTextView` hides the system caret and draws a 3 pt grey bar with a 1 s fade-out/fade-in opacity animation; screenshot frame-diff confirmed position (end of text) and pulse.
- [x] centred empty-page prompt "What's on your mind right now?" in very light grey. Done: `EmptyPagePrompt` overlay (edit mode, empty text, click-through); `--empty-page-smoke` screenshot checked.
- [ ] split Markdown tests out of `EditorPersistenceTests.swift` (KNOWN_ISSUES #3).
