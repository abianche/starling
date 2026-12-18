---
name: docs-map
description: Write, refresh or check Starling's per-area CLAUDE.md docs and the index in docs/ARCHITECTURE.md. Use when asked to document the codebase, map the architecture, write or refresh area docs, or check that docs match the code.
argument-hint: "[check] [<area path>]"
---

# Map the codebase into area docs

Knowledge about the code lives in two layers:

- `docs/ARCHITECTURE.md`: app-wide only. Stack, folder structure, code rules, cross-cutting topics (time and simulation, saving and migrations, localization, privacy, environments), a link to the decisions log (`docs/DECISIONS.md`), and an **Areas** index linking every area doc. Gameplay itself is in `docs/GAME_DESIGN.md`.
- `<area>/CLAUDE.md`: one per area with real logic. Claude Code loads it when working in that folder; humans read it on GitHub.

Area docs describe how the code works today and why. They are not requirements: an issue may change anything in them, and the PR updates the doc to match. The hard rules live in `CLAUDE.md` and `ARCHITECTURE.md`.

Arguments, default none:

- none: write or refresh every area doc and the index.
- `<area path>` (e.g. `lib/domain`): only that area.
- `check`: change nothing; report where docs and code disagree.

This runs under an issue like any other work (see `CLAUDE.md`).

## What is an area

A folder whose logic needs explaining: `lib/domain/`, `lib/data/`, `lib/game/` (and a minigame's own folder once it has real logic), `lib/ui/`, `lib/services/`, and non-app code such as `tool/` scripts. Not generated code, `lib/l10n/`, or folders that only hold trivial code. Prefer fewer, fuller docs over many thin ones.

## Area doc format

Title `# <Area name>`, then a one-paragraph summary of what the area does for the user or the app and what it owns, then these sections in order (drop empty ones):

- `## Flows`: the main paths through the code, as short steps in plain words, naming a screen or class only where it's the place to look. E.g. resume: load the save → simulate the time away in 1-minute steps, capped → show the "while you were away" note.
- `## Rules and edge cases`: invariants, failure handling, non-obvious behaviour. E.g. "A clock moved backwards is ignored: no time passes, nothing is lost or gained."
- `## Why`: reasons behind choices that aren't app-wide decisions; link to the `docs/DECISIONS.md` decisions log for those.
- `## Related`: links to area docs this one depends on or is used by.

Short and factual, same tone as `ARCHITECTURE.md`. Match the tone and level of detail of the existing area docs.

## Rules for the content

- Describe behaviour and reasons, not implementation. No lists of files, classes or functions; no function, variable, constant or storage-key names, plugin options or flags. Name a class only when it is the entry point of a flow or the one owner of a store or plugin.
- Keep numbers users see or that protect data (stat ranges, the offline catch-up cap, evolution thresholds); leave out tuning values (delays, quality settings, durations) that the code already states.
- Write rules as what happens and why, not as "must" or "never", unless it is an app-wide rule from `CLAUDE.md` or `ARCHITECTURE.md`.
- Every statement must be true of the current code. Read the code; don't copy from other docs without checking.
- Each fact lives in one place. App-wide rules stay in `ARCHITECTURE.md`; area detail moves to the area doc, and `ARCHITECTURE.md` links to it.
- No history ("used to", "was changed in #N"). That's what git and the decisions log are for.

## Steps (write or refresh)

1. Read `CLAUDE.md`, `docs/ARCHITECTURE.md` and the existing area docs.
2. List the areas (`find lib tool -type d`, skipping generated and build output). Say which you'll document and why, and which you skip.
3. For each area: read its code and tests, then write or update its `CLAUDE.md` in the area doc format. Tests are the best source for edge cases.
4. Move area-specific detail out of `ARCHITECTURE.md` into the area docs, keeping every fact. Then make sure `ARCHITECTURE.md` has an `## Areas` section with one line per area: link and a short summary.
5. Reply with the areas written, changed or skipped, and any code behaviour that surprised you or looks like a bug (don't fix it).

## Steps (check)

1. For each area doc (or the one given), read it and the area's code.
2. Report each statement the code contradicts, behaviour the doc misses, and areas with no doc, as `<doc>:<line>: <problem>`. Change nothing.
