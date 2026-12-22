# HANDOFF — PromptPad

Current state + where to look. History → [CHANGELOG.md](CHANGELOG.md); open work →
[TODO.md](TODO.md); conventions → [CLAUDE.md](CLAUDE.md) (not duplicated here).

## State (2026-12-22)
- `main`, version `0.1.0` (`VERSION`), no release tags yet. Not distributed beyond local DMGs.
- Gate green: `scripts/verify.sh --all` → build, 76 XCTest, iOS compile, app bundle all PASS.
- Markdown preview feature-complete for the PRD syntax list (TODO.md ▸ Done).
- Agent workflow added today: CLAUDE.md, four agents in `.claude/agents/`, `scripts/verify.sh`, CI
  (`.github/workflows/ci.yml`, runs `verify.sh --app` on macos-latest — first run not yet observed).

## In flight
- Stash-on-open + dustbin shipped in code (55 tests green); every launch opens empty; **visual check pending** — open the app,
  throw a page in the bin, restore it from "Stashed".

## Gotchas worth repeating
- `swift test`'s last line says "0 tests" — read the XCTest `Executed N tests` line instead.
- A plain app launch writes the user's real `prompt.txt`; automation uses smoke flags only.
