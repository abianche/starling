# Starling architecture

Living document. Update it in the same PR as the change it describes. Gameplay is in [GAME_DESIGN.md](GAME_DESIGN.md).

Starling is offline first: the pet lives on the device, with no accounts, server or push service. Most of the structure below is the target layout from the design doc; folders appear as the issues that need them land.

## Stack

- **Flutter** (stable channel), Dart 3, with `material_ui` for Material widgets
- **Game engine:** Flame for the pet's room, sprite animations and minigames
- **State management:** Riverpod (`flutter_riverpod`), hand-written providers without code generation; `flame_riverpod` lets Flame components read them
- **Save storage:** one JSON file in the app support directory from `path_provider` (see Saving)
- **Notifications:** `flutter_local_notifications`, with `timezone` for its scheduling API (see Notifications)
- **Tilt controls:** `sensors_plus` for the accelerometer, `wakelock_plus` to keep the screen on meanwhile
- **Not decided yet:** audio, chosen in its own issue and logged in [DECISIONS.md](DECISIONS.md).

## Folder structure

```
lib/
  main.dart
  l10n/        # ARB files; generated AppLocalizations (gitignored)
  domain/      # pure Dart: pet state, stats, life stages, Simulator, Evolution
  art/         # pure Dart: draws the creature and its egg as pixel grids
  data/        # SaveRepository: the ONLY place that touches storage
  state/       # Riverpod providers: app state shared by the game and the overlays
  game/        # Flame: StarlingGame, PetComponent, one component per minigame
  ui/          # Flutter widgets shown as Flame overlays: need bars, care buttons, menus
  services/    # platform services: local notifications, motion
test/          # mirrors lib/; test/tool/ covers tool/
tool/sprites/  # the sprite script: exports the item, icon, room and minigame PNGs in assets/images/, the app icon and the store art (see its README)
assets/images/ # exported items, icons, room and minigame art, committed
assets/fonts/  # the UI's pixel font and its license
```

## Areas

Each area with real logic gets a `CLAUDE.md` with its flows, rules and reasons, listed here (see the `docs-map` skill).

- [lib/art](../lib/art/CLAUDE.md): the drawing of the creature and its egg.
- [lib/data](../lib/data/CLAUDE.md): the save file, its format versions and migrations.
- [lib/domain](../lib/domain/CLAUDE.md): the pure Dart pet state and game rules.
- [lib/game](../lib/game/CLAUDE.md): the Flame game, its pixel-perfect camera and scene routes.
- [lib/services](../lib/services/CLAUDE.md): the local notifications, and the accelerometer for tilt controls.
- [lib/state](../lib/state/CLAUDE.md): the Riverpod providers for the pet, its save, the away note, the evolution moment, the goodbye, the minigame session and its on-screen steering, the reminder, the save warning, the device's motion, the clock and the pet lab.
- [lib/ui](../lib/ui/CLAUDE.md): the overlays and their shared pixel-art theme.

## Code rules

- `lib/domain/` imports no Flutter or Flame. Every game rule (need decay, sleep, sickness, growth, evolution) lives there and has unit tests.
- Domain code gets the current time as input, never reads the clock itself, so tests and the debug time speed can advance it.
- `lib/art/` imports no Flutter or Flame either. It draws the creature and its egg; Flame turns each drawing, or frame of an animation, into a sprite once per creature and look, then reuses it. Only items, icons, the room, the minigames' art, the app icon and the store art are exported as PNGs.
- Flame components and widgets show state and forward player actions; they don't decide rules.
- Each minigame is its own Flame component, reached through Flame's `RouterComponent`.
- Only `lib/ui/` produces user-facing text.

## State

Who owns what:

| State | Owner |
|---|---|
| Position, animation, physics, the game loop | Flame components |
| A minigame's score during a run | The minigame component; pushed to a provider only when an overlay shows it |
| Pet state (needs, stats, stage, care quality) | A provider in `lib/state/`, the single source of truth |
| Game rules | Pure Dart in `lib/domain/`, called by the providers |
| HUD and menus | Overlays in `lib/ui/`, reading providers as `ConsumerWidget`s |
| Saves and settings | Providers backed by `SaveRepository` |

- The whole app sits in one `ProviderScope`. `StarlingGame` uses `RiverpodGameMixin` and is shown with a `RiverpodAwareGameWidget`; components that read providers use `RiverpodComponentMixin`.
- Components prefer `ref.listen` to `ref.watch`: a watch rebuilds the whole `GameWidget` on every change.
- The pet's clock is not the Flame loop: the pet keeps ageing during minigames and off screen, so the pet provider runs the simulator to the clock provider's time every second while the app is shown, when it's shown again, and before each player action.
- Which scene is shown follows the minigame session provider: the router and the overlays both listen to it.
- A minigame never changes the pet. At the end of a run it reports its result to a provider, and the domain turns that into stat and mood changes.

## Game shell

`StarlingGame` is shown from `main.dart` through a `GameWidget`. The world is a fixed 180×320 portrait canvas scaled by a whole number of physical pixels, with no smoothing, and centred. Around it the background of the room or the minigame goes on to the edges of the screen. Android devices and iPhones are locked to portrait. The overlays are laid out on the same grid at the same scale, over the game area. Scenes are routes of one `RouterComponent`. Details are in [lib/game/CLAUDE.md](../lib/game/CLAUDE.md).

The native splash is the colour of the room's wall, which also fills the screen until the room is loaded, so the start has no flash. It's set in `values/colors.xml` on Android and in both storyboards on iOS; a test checks they match the game. From Android 12 the system adds the app icon in the middle.

## Time and simulation

- `Simulator.advance(state, from, to)` moves the pet forward one step per wall-clock minute boundary crossed, so seconds carry over between calls. The minutes each need has spent towards its next drop are part of the pet state, so short advances add up exactly like one long one. On resume `CatchUp.run(state, lastSeen, now)` simulates the time since `lastSeen`, capped at the last 48 hours before now, and returns an `AwaySummary` as data for the away note; a clock moved backwards adds no time. The pet doesn't tick while the app is hidden, so the whole absence is caught up at once when it's shown again.
- Sleep follows a `SleepSchedule` passed to `Simulator.advance` (22:00–07:00 by default, no settings yet; an hour longer at each end for an Elder), checked in the local time of each minute step, so the pet falls asleep and wakes at the right minute inside a long advance.
- The debug panel, in both flavors until the first store release and then in development only ([#114](https://github.com/abianche/starling/issues/114)), jumps in time by moving the clock provider ahead of the device clock, and runs it at ×1, ×60 or ×1440 to test a whole life in minutes. Neither is saved: the next start continues from a `lastSeen` in the future at ×1, so the pet keeps ageing.

## Saving

- `SaveRepository` stores the pet state, genome included, as versioned JSON together with `lastSeen` and the player's answer about reminders. It saves after every action and when the app goes to the background (`AppLifecycleState.paused`).
- The save is one file, `save.json`, in the app support directory (`getApplicationSupportDirectory()` from `path_provider`). Each flavor has its own app identity on every platform (app ID on Android, bundle ID on iOS), so development and production never share a save.
- Saving is atomic: write `save.json.tmp`, flush it to disk, then rename it over `save.json`. A crash at any point leaves either the old save or the new one, never half a file.
- A save that fails while playing (e.g. a full device) keeps the pet in memory and the old save on disk. The player is told once, and the next save tries again.
- The save is loaded before the app runs. A save that can't be read (damaged, or from a newer format version) is kept untouched: the game doesn't start and a screen says the save is safe, so nothing ever writes over it.
- OS backups may copy the save, so a pet can survive a phone change. Both platforms include the app support directory by default, so there is no platform config:

  | Platform | Covered by | Limits |
  |---|---|---|
  | Android | Auto Backup to the player's Google account, and device transfer | 25 MB per app in the cloud (the save is under 2 KB); at most about once a day, when idle and, by default, on Wi-Fi |
  | iOS | iCloud device backup, and device transfer | Restored only when setting up a device from the backup |

  It depends on the player having backups on, and never moves a pet between Android and iOS. The save then leaves the device, but only for the player's own account; the developer never receives it. On Android, reinstalling on the same phone can restore the save too, so uninstalling is not a sure way to start over.
- A restored save is an ordinary save with an older `lastSeen`: the usual catch-up covers the gap, so the pet may lose recent progress and some care quality, never its life. There is no merging; the restored file is the save. Known limit: it can say reminders were accepted on a phone that never granted the permission, and they then stay off without a new prompt ([#150](https://github.com/abianche/starling/issues/150)).
- Every save goes through this one interface, so an optional online feature such as cloud backup can be added later without touching game logic.
- **Save format changes are migrations.** The save is the only copy of the player's pet, so every format change bumps the format version by one and adds a migration step; a released version is never edited. Each migration has a test that loads a save of every older version and checks the pet survives with its name, stage and stats. This is the only exception to the no-fallbacks rule.

## Localization

- English and Italian through Flutter `gen-l10n` (`l10n.yaml`). Every user-facing string is a key in `lib/l10n/app_en.arb` (the template) and `lib/l10n/app_it.arb`; a test fails if the two files' keys differ.
- `AppLocalizations` is generated into `lib/l10n/` on every `pub get`, `analyze` and `test`, and is gitignored. Its delegates include `material_ui`'s `GlobalMaterialLocalizations.delegates`.
- The game follows the device locale; any other locale gets English, the first supported locale.

## Notifications

- After each save, if the player wants reminders, the simulator runs ahead to find when a need will next drop below 20, and one local notification is scheduled for that moment, replacing the previous one. A moment in the night moves to wake-up time.
- An in-game panel offers reminders once, when the player closes their first away note, never on first launch. Only a yes opens the system's permission prompt. The answer is kept in the save, and a no is final until there is a settings screen.
- The text uses the pet's name, or "Your pet" while it has none.
- Notifications are gentle and never guilt-trip ("Starling is getting hungry", not "Starling is suffering").

| Platform | Reminders | Permission prompt | While the game is open |
|---|---|---|---|
| Android | Yes, possibly some minutes late (inexact alarms); kept across a reboot | Android 13 and later | Shown |
| iOS | Yes | Yes | Not shown |

## Privacy

The game sends nothing off the device; only the player's own OS backup can copy the save (see Saving). It has no accounts, network calls, ads or analytics, and the audience includes kids.

## Environments

Starling runs on Android and iOS only, phones and tablets. Both have `development` and `production` flavors with distinct application IDs (Android product flavors, and matching schemes on iOS), so a development build never touches a real pet. There is no runtime configuration or keys. Do not commit signing material. Android production releases are signed locally with an upload keystore kept outside the repo and read through the gitignored `android/key.properties`; without it a production release build fails. Signing, the fastlane uploads and the version scheme are in [environments.md](environments.md).

## Decisions

What was decided and why is in the [decisions log](DECISIONS.md). A change that makes an app-wide decision adds a row there in the same PR.
