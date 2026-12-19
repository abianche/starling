# Domain

The pure Dart rules of the pet, with no Flutter or Flame. Today it holds the pet's state: its name, the four needs, the four growth stats, its life stage, when it hatched, and whether it is asleep or sick.

## Flows

- New game: `PetState.newEgg` lays an egg with the player's chosen name, full needs and zero growth stats, awake and well, not yet hatched.
- Change: rules never edit a pet; they build a new state from the old one with the changed values.

## Rules and edge cases

- Every need and growth stat is a whole number from 0 to 100. Values outside the range are clamped whenever a state is built, so a rule can add or subtract without checking bounds.
- Life stages run Egg, Hatchling, Fledgling, Juvenile, Adult. The hatch time is empty while the pet is an egg and, once set, is never cleared.

## Why

- The state is immutable so the simulator can step it forward and tests can compare snapshots by value.

## Related

- [Game design](../../docs/GAME_DESIGN.md) › Stats and needs, Life cycle and evolution.
