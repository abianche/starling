# Starling

Offline-first virtual pet game in Flutter and Flame (no backend). Read `docs/ARCHITECTURE.md` before any task, and the parts of `docs/GAME_DESIGN.md` the task touches.

Areas of the code (e.g. `lib/domain/`) can have their own `CLAUDE.md` describing their flows, rules and reasons. Read it before changing that area, and update it in the same PR when behaviour changes. It describes the current code, not requirements: an issue may change what it says. The `docs-map` skill writes and checks them.

## Rules

- **No fallbacks or backward compatibility, ever.** Starling is a new game with no legacy players, data, or APIs to support. Use only the current recommended approach for every library and service. Do not add fallback code paths, legacy aliases, deprecated options, compatibility shims, or migration code for old formats. When something changes, replace it outright. The one exception is the save format (below).
- **`docs/GAME_DESIGN.md` is the source of truth for gameplay.** When a design decision changes, update it in the same PR.

## Workflow

- Every piece of work starts from a GitHub issue. No issue, no code.
- One issue = one branch = one PR. Branch name: `<type>/<issue#>-<short-slug>` (e.g. `feat/12-catch-minigame`).
- PR description must contain `Closes #<issue>`.
- Only the human merges. Bots never merge, force-push to `main`, or close issues by hand.

## Definition of done

1. `dart format .` leaves no changes
2. `flutter analyze` reports zero issues
3. `flutter test` passes
4. New logic has tests; every acceptance criterion in the issue is met
5. CI is green on the PR

## Hard rules

- Never commit secrets or signing material.
- Game rules (stats, simulation, evolution) are pure Dart in `lib/domain/` with unit tests; Flame only draws and runs minigames.
- Every save goes through `SaveRepository`; nothing else touches storage.
- The pet lives only on the player's device, so a save format change must never lose it: every change bumps the save format version and ships a migration with a test that loads saves of every older version (see `docs/ARCHITECTURE.md` › Saving).
- The pet never dies. No permadeath, no guilt-tripping notifications.
- Offline first: no accounts, server, network calls, ads or analytics SDKs. The audience includes kids.
- Never use the Tamagotchi name or its egg-shaped device (Bandai).
- New pub packages must be justified in the PR description.
- Don't touch code unrelated to the current issue.

## Tools

- Run `gh` as a bare command (no `cd … &&` prefix): the shell already starts in the repo, and only a command starting with `gh` matches the sandbox exclusion.

## Keep it short

Usage is limited. Write short issues, PR descriptions and review comments. No restating the diff, no filler.
In chat, write issues and PRs as full links: [#12](https://github.com/abianche/starling/issues/12), [PR #13](https://github.com/abianche/starling/pull/13). Never a bare `#12`.
