# Art

Draws the pet and its egg as pixel art from parameters, in pure Dart with no Flutter or Flame. It gives a grid of 64×64 colours; `lib/game/` turns it into a sprite, and the sprite script (`tool/sprites/`) shares the pixel helpers for its items.

## Flows

- Creature: body with light from the top left → head feathers, wings, belly and speckles → eyes, beak, cheeks and feet → stray feathers if scruffy, a sweat drop if sick → a dark outline around everything → the ground shadow.
- Adult forms: each form sets the body's width, the number of head feathers and whether it's scruffy, and has its own palette.
- Expressions: idle, happy, sad, asleep and sick change the eyes, mouth and cheeks, not the body.
- Egg: a pale blue egg with speckles.

## Rules and edge cases

- The same parameters always give the same pixels. Tests hold a fingerprint of every form in every look, so a change to the drawing shows up as a failed test.
- Every pixel is either clear or solid, except the see-through ground shadow.

## Why

- Drawing while the app runs, not from exported PNGs, because there will be too many genomes to export. See the [decisions log](../../docs/DECISIONS.md).
- Its own folder, as `lib/game/` is Flame only and `lib/domain/` holds game rules; the script can't use code that needs Flutter.

## Related

- [lib/game](../game/CLAUDE.md): shows the drawings in the room.
- [Sprite script](../../tool/sprites/README.md): exports the items.
