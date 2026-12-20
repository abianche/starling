# State

The Riverpod providers shared by the Flame game and the overlays. Today they hold the pet, kept moving with the clock, and the clock itself. They call the rules in `lib/domain/` and decide none of their own.

## Flows

- Start: the pet provider lays a new egg (`PetState.newEgg`) and remembers the clock's time as the last time it was simulated to. Saving and loading come with `SaveRepository`.
- Time: every second the pet provider runs `CatchUp.run` from the last simulated time to the clock's time, with the default sleep hours. A long gap (the app suspended, the clock moved forward) simulates at most its last 48 hours, like the offline catch-up.
- Player action: a care action (meal, snack, bath, cuddle, medicine), starting a nap or waking from one first brings the pet up to the clock's time, then applies the domain rule at that time. A care action returns the domain's result, so the UI can say why one was refused.

## Rules and edge cases

- The pet provider is the single source of truth for the pet; widgets and components only read it and call its actions.
- A clock moved backwards adds no time: the pet waits until the clock passes the latest time it was simulated to, so no minute counts twice. Actions in the meantime happen at that latest time.
- The clock provider is the only place that reads the device clock. Tests override it with a fake clock and move the pet with an explicit tick, or with the periodic timer inside `testWidgets`, where timers run on fake time.

## Why

- Ticking every second, rather than every minute, keeps the pet within a second of the minute boundary that changes it; a tick that crosses no boundary leaves the same state, so nothing rebuilds.
- Catching up before each action means the action lands on the pet as it is now, not as it was at the last tick.

## Related

- [Domain](../domain/CLAUDE.md): the rules these providers run.
- [Game](../game/CLAUDE.md): reads the providers from Flame components.
