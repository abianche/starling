# Art

Draws the pet and its egg as pixel art from the pet's genome, in pure Dart with no Flutter or Flame. It gives a grid of 64×64 colours; `lib/game/` turns it into a sprite, and the sprite script (`tool/sprites/`) shares the pixel helpers for its items.

## Flows

- Creature: body with light from the top left, the tail behind it → head feathers, markings, wings and belly → the form's own mark → eyes, beak, cheeks and feet → stray feathers if scruffy, a sweat drop if sick → a dark outline around everything → the ground shadow.
- Genome: the body gene shapes the outline, the palette gives every plumage colour and one accent for markings and feather tips, and the eyes, wings, tail and markings genes each pick a drawing.
- Young forms: a Hatchling, a Fledgling and the four Juvenile lines are the same design, smaller and on the same ground, with a face, wings and tail of their own proportions: the younger, the bigger the face and the shorter the wings. A Hatchling has one round tuft of down. Swift is slim with head feathers swept to one side, Clever has short pale brows, Sturdy is broad with one feather, and Gentle has a curled one.
- Adult forms: each of the nine sets the body's width, the number of head feathers and whether it's scruffy, on any genome. Forms that share these have a mark of their own: Sage long pale brows, Lumen a golden star, Aurora golden feather tips, Muddle tousled head feathers, Mope drooping ones.
- Expressions: idle, happy, sad, asleep and sick change the eyes, mouth and cheeks, not the body.
- Egg: a pale, speckled shell in the genome's palette. The other genes don't show until it hatches.

## Rules and edge cases

- The same parameters always give the same pixels. Tests hold a fingerprint of a creature of every form in every look, and of the egg, so a change to the drawing shows up as a failed test.
- Every combination of genes, form and look stays inside the sprite, with room for the outline.
- Closed eyes are drawn dark or pale, whichever stands out more from the plumage, mask or eye ring around them. Open eyes on pale plumage or among stripes get a dark rim, so their white doesn't fade into them.
- Sad brows rise in the middle, which looks worried rather than cross. They are drawn dark or pale in the same way, judged on the pixels they cover, and sit lower on a head too small for them. Sage and Clever tilt their own brows instead.
- Every pixel is either clear or solid, except the see-through ground shadow.

## Why

- Drawing while the app runs, not from exported PNGs, because there will be too many genomes to export. See the [decisions log](../../docs/DECISIONS.md).
- Its own folder, as `lib/game/` is Flame only and `lib/domain/` holds game rules; the script can't use code that needs Flutter.

## Related

- [lib/domain](../domain/CLAUDE.md): the genome.
- [lib/game](../game/CLAUDE.md): shows the drawings in the room.
- [Sprite script](../../tool/sprites/README.md): exports the items.
