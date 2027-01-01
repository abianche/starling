# State

The Riverpod providers shared by the Flame game and the overlays. Today they hold the pet, kept moving with the clock and saved after each change the player makes, the away note waiting to be shown, the evolution moment, the goodbye to a retired pet, the minigame session, the on-screen steering of a minigame, the player's answer about reminders and the scheduled reminder, the warning about a failed save, the clock itself, the debug tools, the pet lab, the build's flavor, the device's motion, the save repository and what loading the save found at start. They call the rules in `lib/domain/` and decide none of their own.

## Flows

- Start: with a save, the pet provider starts from the saved pet and catches it up from `lastSeen` to the clock's time; without one it lays a new egg (`PetState.newEgg`) at the clock's time, with a random seed that gives its genome, and saves it at once. With an unreadable save there is no pet: the app shows its screen instead of the game.
- Time: while the app is shown, every second the pet provider runs `CatchUp.run` from the last simulated time to the clock's time, with the default sleep hours, which are longer for an Elder. A long gap (the app suspended, the clock moved forward) simulates at most its last 48 hours, like the offline catch-up.
- Player action: warming the egg, naming the hatched pet, a care action (meal, snack, bath, cuddle, medicine), starting a nap or waking from one first brings the pet up to the clock's time, then applies the domain rule at that time. A care action returns the domain's result, so the UI can say why one was refused. Every action then saves the pet, refused or not.
- Hidden and shown again: ticking stops when the app is hidden. When it's shown again, just before `resumed`, the pet catches up the whole time away and ticking restarts.
- Away note: a start from a save or a return after 30 minutes or more keeps the catch-up's summary for the note until the player dismisses it. A shorter absence leaves a note that is still open as it is; a longer one replaces it.
- Evolution moment: starts when the named pet has grown into a stage the player hasn't seen, first while the room plays the animation, then while the new stage is announced. Closing it marks that stage as seen and saves. A pet that grew again in the meantime gets another moment. It waits while the player is in the minigame menu, a minigame or its results.
- Minigame: the session goes from the menu to a run, then its results, then back to the room. Picking a game brings the pet up to date and asks the domain whether it refuses; a refusal stays in the menu. Finishing rewards the pet and saves it, once per run. Leaving midway gives and costs nothing. Hiding the app pauses a run until the player resumes it.
- Steering: the on-screen controls of a minigame report which way is held; with two held, the last pressed counts. Any change of the minigame session, such as a pause, lets go of them, because the controls disappear without hearing the finger lift.
- Background: when the app goes to `paused`, the pet is caught up to the clock's time and saved. Ticks alone don't save.
- Failed save: the pet stays in memory as it is, the error goes to Flutter's error log and the save warning opens. Nothing retries by itself: the next save writes the pet as it is then. The warning opens once per run of failures; a save that works closes it if it's still open, and lets the next failure warn again.
- Reminder: when the player has said yes, every save looks ahead for the next need to drop below 20 and replaces the one scheduled notification with it. With no such need, the old one is just cancelled.
- Reminder offer: closing the first away note offers reminders, once. The answer is saved; a yes then opens the system's permission prompt and schedules. Closing the app without answering asks again after the next away note.
- Debug tools (both flavors until the first store release, then development only: [#114](https://github.com/abianche/starling/issues/114)): a time jump ticks the pet, moves the clock's offset ahead and then acts like a return to the app, so the pet catches up, the away note shows from 30 minutes, and the pet is saved. The jumps to bedtime and wake-up follow the sleep hours of the pet's stage. Setting the state brings the pet up to date, edits it through `DebugEdit` and saves. The time speed (×1, ×60 or ×1440) changes how fast the clock runs from its current time on, and saves, so the reminder moves too. A new egg clears the offset and any note, and starts at the device's time, keeping the speed.
- Goodbye: shown while the pet is a retired Elder, after the naming, the evolution moment and any minigame. Closing it replaces the Elder with its egg, laid at that moment, saves, and drops a pending away note, which was about the Elder. That counts as closing the note, so a player never asked about reminders gets the offer then: after a goodbye is a calm moment too. That the pet has retired is saved with it, so a goodbye cut short by closing the app shows at the next start.
- Pet lab (part of the debug tools): opens on a random seed and keeps the seeds seen until it's closed, to go back and forward through them. A seed gives its genome; single genes can then be changed, which the lab reports as no longer matching the seed until they match again. Adult forms can be shown as Elders; the choice is kept while another form is shown.

## Rules and edge cases

- The pet provider is the single source of truth for the pet; widgets and components only read it and call its actions.
- A clock moved backwards adds no time: the pet waits until the clock passes the latest time it was simulated to, so no minute counts twice. Actions in the meantime happen at that latest time.
- The save repository, the load result and the motion have no default: `main` provides them, and tests override them with fakes, so no code path can start a new pet by accident.
- Reminder updates run one at a time, so two quick saves leave one notification. A failed update doesn't fail the save; it reaches the app's error handler.
- The reminder's time is given in the device's time, without the debug offset and speed. One already due by the time it would be set, which only happens sped up, is skipped. Its text comes from `lib/ui/`, provided by `main`.
- The reminders answer belongs to the player, not the pet: a new egg keeps it.
- A failed save never stops what asked for it: a yes to reminders still opens the permission prompt, and the next save keeps the answer.
- The clock provider gives the device clock moved by the debug offset and speed; without the debug tools it's always the device's time. The speed also applies while the app is hidden, so at ×1440 two real minutes away already reach the 48-hour cap. It isn't saved: a restart runs at ×1. Only `clock.dart` reads the device clock. With the debug tools, a save with `lastSeen` in the future starts the offset there, so the pet keeps ageing after a jump and a restart; real time spent closed is then absorbed until the device passes `lastSeen`.
- The pet lab never reads or changes the player's pet or its save.
- In the pet lab, a new seed after going back drops the seeds ahead, and moving to any seed undoes the gene changes. A seed that isn't a whole number from 0 to 4,294,967,295 is refused and changes nothing.
- Tests override the egg seed provider with fixed seeds, as only it draws random numbers.
- Tests override the clock provider (or the device clock, to test the offset) with a fake clock and move the pet with an explicit tick, or with the periodic timer inside `testWidgets`, where timers run on fake time.

## Why

- Ticking every second, rather than every minute, keeps the pet within a second of the minute boundary that changes it; a tick that crosses no boundary leaves the same state, so nothing rebuilds.
- Ticks stop while hidden because the system may let a few run in the background, and each would use up time away that the note is meant to report.
- The save warning doesn't open for every failure because on a full device each action's save fails, and a panel after every tap would make the game unplayable.
- The answer is saved before the permission prompt, so it's kept if the app closes there, and the pet is saved again after it, because iOS drops a notification scheduled without permission.
- A new egg is saved straight away because its look is random: if the app died before the first save, the next start would show another egg.
- The stage last seen is saved with the pet, so a moment cut short by closing the app plays at the next start.
- Catching up before each action means the action lands on the pet as it is now, not as it was at the last tick.

## Related

- [Domain](../domain/CLAUDE.md): the rules these providers run.
- [Art](../art/CLAUDE.md): the forms and expressions the pet lab picks from.
- [Services](../services/CLAUDE.md): the notifications the reminder is scheduled with, and the motion tilt controls read.
- [Game](../game/CLAUDE.md): reads the providers from Flame components.
