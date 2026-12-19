# Domain

The pure Dart rules of the pet, with no Flutter or Flame. It holds the pet's state (its name, the four needs, the four growth stats, its life stage, when it hatched, and whether it is asleep or sick) and the `Simulator` that moves it through time.

## Flows

- New game: `PetState.newEgg` lays an unnamed egg with full needs and zero growth stats, awake and well, not yet hatched.
- Time: `Simulator.advance(state, from, to)` takes one step per wall-clock minute boundary between the two times. Each step adds a minute to every need's decay progress and lowers the need by 1 when the progress reaches its interval (Fullness 12, Energy 15, Mood 10, Hygiene 20). Mood adds two minutes per step while Fullness, Energy or Hygiene is below 25.
- Change: rules never edit a pet; they build a new state from the old one with the changed values.

## Rules and edge cases

- Every need and growth stat is a whole number from 0 to 100. Values outside the range are clamped whenever a state is built, so a rule can add or subtract without checking bounds.
- Time running backwards (`to` before `from`) changes nothing. Sleep and stage-based rates don't exist yet: every pet decays at the awake rate.
- Life stages run Egg, Hatchling, Fledgling, Juvenile, Adult. The name and the hatch time are empty while the pet is an egg and, once set, are never cleared.

## Why

- The state is immutable so the simulator can step it forward and tests can compare snapshots by value.
- Leftover minutes live in the state (`DecayProgress`), not in the clock: later rules change rates (sleep, hatchlings, low needs), and a drop schedule tied to clock minutes can't express rates like every 2.5 minutes.
- Steps count minute boundaries rather than whole elapsed minutes, so a caller advancing every few seconds still sees the pet decay.

## Related

- [Game design](../../docs/GAME_DESIGN.md) › Stats and needs, Life cycle and evolution.
