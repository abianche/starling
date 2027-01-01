# Art

Draws the pet and its egg as pixel art from the pet's genome, in pure Dart with no Flutter or Flame. It gives a grid of 64×64 colours, or 80×80 for a frame of an animation; `lib/game/` turns it into a sprite, and the sprite script (`tool/sprites/`) shares the pixel helpers for its items.

## Flows

- Creature: body with light from the top left, the tail behind it → head feathers, markings, wings and belly → the form's own mark → eyes, beak, cheeks and feet → stray feathers if scruffy, a sweat drop if sick → a dark outline around everything → the ground shadow.
- Genome: the body gene shapes the outline, the palette gives every plumage colour and one accent for markings and feather tips, and the eyes, wings, tail and markings genes each pick a drawing.
- Young forms: a Hatchling, a Fledgling and the four Juvenile lines are the same design, smaller and on the same ground, with a face, wings and tail of their own proportions: the younger, the bigger the face and the shorter the wings. A Hatchling has one round tuft of down. Swift is slim with head feathers swept to one side, Clever has short pale brows, Sturdy is broad with one feather, and Gentle has a curled one.
- Adult forms: each of the nine sets the body's width, the number of head feathers and whether it's scruffy, on any genome. Forms that share these have a mark of their own: Sage long pale brows, Lumen a golden star, Aurora golden feather tips, Muddle tousled head feathers, Mope drooping ones.
- Elder: any adult form grown old. Its plumage fades towards silver, the markings less, and it has a white beard under the beak; the rest is its adult drawing.
- Expressions: idle, happy, sad, asleep and sick change the eyes, mouth and cheeks, not the body.
- Animations: each look is a loop of frames, each one an expression, a pose and a time. Idle only breathes; happy hops once every few seconds and breathes in between; asleep breathes slowly; sad and sick sway slowly.
- Gestures: short runs of frames an idle creature plays once: a blink, a look to each side, a wing shuffle, a tail wag, a ruffle of the head feathers. `lib/game/` decides when.
- Poses: first the parts are drawn in their place, then the whole drawing moves by whole pixels, then the outline and the shadow are added. The wings turn outwards around the shoulder, the tail bends up or down from its root, and the head feathers turn around theirs (Gentle's curl shifts instead). A squash takes rows out below the face, a hop lifts everything but the shadow and opens the wings, and a sway bends the body below the face, with the tail and the head feathers dragging behind.
- Egg: a pale, speckled shell in the genome's palette. The other genes don't show until it hatches.

## Rules and edge cases

- The same parameters always give the same pixels. Tests hold a fingerprint of a creature of every form in every look, and of the egg, so a change to the drawing shows up as a failed test.
- Every combination of genes, form and look stays inside the sprite, with room for the outline.
- A frame has 8 empty pixels on every side of the drawing, because some creatures already fill the 64×64 and a hop, a sway or open wings go out of it. Longer wings open less, to stay inside.
- No part goes back and forth three times a second or more.
- Where the tail or the body bends, a pixel is added if two would only touch at a corner, so the outline doesn't cut a thin tail in two.
- A blink is the asleep face, which differs from idle only in the eyes. Happy eyes are drawn closed, so a happy pet doesn't blink.
- Only adult forms grow old; asking for a young Elder is a bug and fails an assertion.
- Closed eyes are drawn dark or pale, whichever stands out more from the plumage, mask or eye ring around them. Open eyes on pale plumage or among stripes get a dark rim, so their white doesn't fade into them.
- Sad brows rise in the middle, which looks worried rather than cross. They are drawn dark or pale in the same way, judged on the pixels they cover, and sit lower on a head too small for them. Sage and Clever tilt their own brows instead.
- Every pixel is either clear or solid, except the see-through ground shadow.

## Why

- Poses come before the outline, because rows or parts moved on their own would leave gaps in it. The head sways as one piece, since a bend across it would distort the eyes.
- Drawing while the app runs, not from exported PNGs, because there will be too many genomes to export. See the [decisions log](../../docs/DECISIONS.md).
- Its own folder, as `lib/game/` is Flame only and `lib/domain/` holds game rules; the script can't use code that needs Flutter.

## Related

- [lib/domain](../domain/CLAUDE.md): the genome.
- [lib/game](../game/CLAUDE.md): shows the drawings in the room.
- [Sprite script](../../tool/sprites/README.md): exports the items.
