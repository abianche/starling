# Game

The Flame side of Starling: draws the pet in its room and runs each minigame. It owns the camera that keeps the pixel art crisp and the router that switches between scenes. It decides no game rules.

## Flows

- Start: `main.dart` shows `StarlingGame` in a `RiverpodAwareGameWidget` inside the app's `ProviderScope`, with the need bars, care buttons, egg hint, minigame, reminder offer, away note, goodbye, evolution and naming overlays active → the game adds its router to the world → the router opens the room → the room loads its pictures and adds the `PetComponent`, and everything appears together. Until then the screen is the wall's colour, like the splash.
- Room: the room is one picture by day and one by night, which differ only in the window. It shows night while the pet sleeps for the night, not while it naps.
- Around the game: a backdrop behind the camera fills the whole screen. It stretches the edges of the scene's background outwards, on the game's grid, so the wall and the floor of the room, or the scene of a minigame, go on. It draws a minigame's background inside the game too, and moves it up with the rest; the room's stays until the minigame is loaded.
- App state: a component with `RiverpodComponentMixin` registers `ref.listen` through `addToGameWidgetBuild` before `super.onMount`, then reads the current value after it (`ref` works only once mounted). The pet, the room and the router do this.
- Pet look: the pet component listens to `PetLook.of` of the pet provider and plays the matching animation, drawn by `lib/art/`: the egg until it hatches, then sick first, then asleep (nap or night), then happy at Mood 75 or more, sad below 25, idle otherwise.
- Sprites: when the pet loads, every frame of every look and gesture of its genome in its current stage or form is drawn once into the game's image cache; after that a change of look only switches animation, from its first frame. When the pet grows or a new egg replaces it, the old frames stay until the new ones are drawn. An Elder has sprites of its own and plays each frame, and the "z"s, half as long again. The egg, the evolution flicker and the minigames use still sprites.
- Idle gestures: an idle pet blinks every 2 to 6 seconds and makes another gesture every 5 to 12, at random. One that falls due while the pet is breathed out waits until it has breathed in, up to 1.2 seconds more (1.8 for an Elder). Its line sets its temperament: how long it waits and which gestures it favours. The young have none, and an Elder waits half as long again. A change of look, a cuddle or growing ends a gesture at once.
- Asleep: two "z"s rise beside the pet's head, unless it's sick or growing.
- Evolution moment: a pet that grew into a stage the player hasn't seen keeps its old form, behind the naming panel too. Once it has a name, it flickers between the old and new form with a golden halo for about 2 seconds, stays in the new form for a moment, and the overlay then names it. However many stages passed, there is one animation, from the last form seen to the current one. If the pet grows again before the player closes the overlay, the animation starts over into the newest form. Taps on the pet do nothing meanwhile, and a new egg ends it.
- Cuddle: a tap on the pet calls the pet provider's `care(CareAction.cuddle)`; a refusal (asleep) changes nothing on screen. An accepted one plays the reaction: a heart rises beside the head for a second and the pet makes its happy face, unless it's sick. More taps meanwhile are cuddles too but don't start it over. Falling asleep, growing or a new egg ends it.
- Egg: a tap on the egg warms it instead, and it wobbles sideways in whole game pixels, so it stays on the pixel grid. Taps past the last one that counts still wobble it.
- Minigame: the router follows the minigame session in `lib/state/`. A run pushes the game's own route, built anew each time; its results or leaving go back to the room. The game reports its score once, from 0 to 1, through the base every minigame extends.
- Catch: what falls is planned when the run starts → the tilt of the device or the on-screen buttons move the basket → each drop is caught, or not, as it reaches the basket's rim → at 45 seconds the score is reported. The basket follows the lean from the first reading, smoothed. A button moves it at a steady speed from where it is, and it stays there until the player leans 10° away from how they held the device then.
- Memory Song: the creature sings the round, lighting its keys one by one → the player repeats it → it cheers, one note is added and the next round starts. A wrong key shows the right one for about a second, then the score is reported; at 60 seconds it's reported straight away.
- Tug of War: the beats are fixed → a ring closes in on a drum and reaches it on the beat → a tap in time pulls the rope one step to the pet, and a mistimed tap or a beat without one lets the rival pull → at 30 seconds the score is reported by where the rope is. The rival is a random Fledgling of another colour than the pet, new each run, so its sprites are freed with the run instead of staying in the game's image cache.
- Pause: while the run is paused its route's time stands still but it stays drawn. Going to the background pauses it, and only the player resumes it.
- Resize (rotation or multitasking on iPad, a large Android screen, moving to a display with another pixel density): the viewport picks the largest whole scale that fits, in physical pixels, re-centres the game and zooms the camera to that scale. The overlays compute the same grid, so they sit exactly over the game (see [lib/ui](../ui/CLAUDE.md)).

## Rules and edge cases

- The world is 180×320 game pixels with the origin at the top-left, whatever the screen.
- Each game pixel is a whole number of physical pixels, never below 1. The game's top-left corner sits on a whole physical pixel, and the backdrop fills the space left over.
- The scale counts physical pixels, so a phone at a fractional pixel ratio (e.g. 2.625) still gets an even grid.
- Sprites draw with no smoothing (`FilterQuality.none`, `Paint`'s default). Flame's parallax defaults to `low`, so a parallax needs `none` passed in.
- Every Android device (tablets and foldables too) and iPhones are locked to portrait; newer Android versions ignore the lock on large screens. iPad keeps every orientation, which multitasking requires, with more of the wall and floor on the sides.
- The pet stands above the middle of the room, where neither the need bars nor the care buttons cover it, hopping included, even on a short screen with the medicine button in Italian.
- The edges of a background have nothing that would look odd stretched, and its last row is one colour. The room's are the same by day and by night.
- Every scene is a route of one `RouterComponent`: the room is the initial route, and each minigame has its own.
- In Catch the leaves at the top are drawn twice: in the background, and over what falls, so it comes out from behind them.
- The marks the flag moves between in Tug of War are part of its background, so they and the flag's travel change together.
- Catch uses the sensor and keeps the screen on only while a run is played, not while it's paused. After a pause the first reading is the middle again, since the player may hold the device another way.
- Which side is right depends on the edge that is up at the first reading, so Catch works on an iPad in any orientation and for a player lying on their side. A device lying almost flat counts as upright portrait, so on an iPad lying flat in landscape the tilt follows the wrong axis; the buttons still work.
- In Catch all the fruit lands before the end, and two drops in a row are never too far apart for the basket to reach both.
- In Memory Song a key counts as the finger lands, and only on the player's turn, which starts as the last note goes dark. Coming back from a pause sings the round again, unless a mistake already ended it.
- In Tug of War a tap counts anywhere but on Leave, as the finger lands, and belongs to the nearest beat. Each beat gives one pull, so a tap just early or late costs one step, not two. A further tap out of time costs another; one in time does nothing. Coming back from a pause, the game stands still for a second.
- The Leave button covers a minigame's top right corner. Catch keeps its ground clear of play for its two buttons, and draws everything but the time bar higher where a system bar covers the bottom of the game, because the buttons move up by as much. Memory Song moves up the same way, keys included.
- The game owns only what is on screen (positions, animation, physics, a minigame's running score). Pet state lives in providers in `lib/state/` (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md) › State).
- The gestures' randomness comes from a provider, only for show and never saved; tests override it.
- Widget tests that load the game wrap it in a `ProviderScope` and a `RiverpodAwareGameWidget` (a plain `GameWidget` crashes the Riverpod mixin), find it by that exact type, run it in `tester.runAsync` and use `pump`, not `pumpAndSettle`, because the game loop never settles. Pump once more after `game.ready()` so the game widget rebuilds and registers the components' listeners, and pump past Flame's tap recogniser countdown (about 40 ms) after a tap. With `flame_test`, give `FlameTester` a `createGameWidget` that returns the `RiverpodAwareGameWidget` and a `pumpWidget` that wraps it in the scope (see `test/game/room/pet_component_test.dart`).

## Why

- A pause stops the route's time, not the engine, because Flame restarts the engine by itself when the app is shown again.
- The evolution flicker stays under three flashes a second, for players sensitive to them.
- Catch plans its drops by when they land, not when they appear: later ones are faster and would catch up with earlier ones, asking the basket to be in two places at once. A fruit counts as caught a little further from the basket than a rock hits it, so close calls go the player's way.
- Memory Song never sings faster than a note every 0.4 seconds, so a key sung twice in a row stays under three flashes a second. The drum of Tug of War pulses at most every 0.6 seconds for the same reason.
- Tug of War moves the rope by the same step on every beat, so only a hit on all of them takes it to the end: the place of the rope is the score, with nothing else to show.
- The ring of Tug of War has a picture for each size, since resized pixel art gets uneven pixels.
- The backdrop waits for the room, because its picture has the window too: drawn earlier, a start at night would first show the day.
- Components use `ref.listen`, not `ref.watch`: a watch rebuilds the whole `GameWidget` on each change.
- Flame's own fixed-resolution viewport scales by fractions, which makes some game pixels wider than others. See the [decisions log](../../docs/DECISIONS.md) for the resolution and orientation.

## Related

- [lib/art](../art/CLAUDE.md): draws the pet and its egg.
- [lib/state](../state/CLAUDE.md): the minigame session the router follows, and the motion and on-screen steering Catch reads.
- [lib/services](../services/CLAUDE.md): the accelerometer behind it.
- [Sprite script](../../tool/sprites/README.md): draws the room and the minigames' art.
