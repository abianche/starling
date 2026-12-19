# Decisions log

App-wide decisions and why they were made, newest last. Add a row in the same PR as the change. [Architecture](ARCHITECTURE.md) describes how the code works today; [Game design](GAME_DESIGN.md) holds gameplay decisions.

| Date | Decision | Why |
|------|----------|-----|
| 2026-12-17 | Flutter + Flame, mobile first, desktop as an extra | One codebase for every platform; Flame covers sprites and minigames without leaving Flutter |
| 2026-12-17 | Offline first: no accounts or server, every save through `SaveRepository` | The core game must work without a connection; one save interface lets optional online features come later |
| 2026-12-17 | Game rules in pure Dart with unit tests; Flame only draws and runs minigames, each its own component | Rules can be tested and fast-forwarded without a device |
| 2026-12-17 | The pet never dies; free for now, with no third-party ads or analytics SDKs; gentle notifications | A global audience that includes kids; neglect should cost care quality, not the game |
| 2026-12-18 | `development` and `production` flavors on Android and iOS; Android production releases are signed locally from a keystore outside the repo via `android/key.properties`, with no debug-key fallback | A development build never touches a real pet; signing material never enters the repo or CI |
| 2026-12-18 | Store uploads (Play closed testing, TestFlight) use fastlane, run locally on a clean `main`; store keys stay outside the repo, with their paths in gitignored `.env` files | Flutter's documented approach; keeps store keys and signing out of CI, and every store build matches a commit on `main` |
| 2026-12-19 | `development` and `production` flavors on macOS, Windows and Linux too; a desktop build without `--flavor` fails | A desktop dev build no longer shares the real save; no silent default flavor |
| 2026-12-19 | A fixed 180×320 portrait canvas, scaled by a whole number of physical pixels and letterboxed; Android devices and iPhones locked to portrait | Pixel art stays crisp on every screen; portrait suits one-handed care on phones |
| 2026-12-19 | Riverpod for app state, hand-written providers without code generation, bridged to Flame with `flame_riverpod`; pet state, saves and settings live in providers, Flame owns only what happens on screen | Several dependent pieces (repository, simulator clock, notifications, settings, minigame HUD) need wiring and test overrides; no build step while providers are few |
| 2026-12-19 | MVP scope: three minigames (Catch, Memory Song, Tug of War) and all nine adult forms; Tug of War unlocks at Fledgling; sleep follows the schedule, with naps the player starts; no shop in the MVP | Play should pick among all four lines from the start, and the parametric sprites make extra forms cheap; Tug of War at Juvenile came after the day-4 branch, so the Sturdy line was unreachable |
| 2026-12-19 | Starting values for sleep, naps, care actions, Bond, coins, minigame costs and refusals, egg hatching, day-4 ties and the away note, in the game design | Domain issues need exact numbers to test; tuned in milestone 6. Medicine is free when the player can't afford it (kind, never cruel) |
| 2026-12-19 | `Simulator.advance(state, from, to)` steps once per wall-clock minute boundary; each need's progress towards its next drop is kept in the pet state | Short and split advances give the same pet as one long one, and later rate changes (sleep, hatchlings) need no clock alignment |
