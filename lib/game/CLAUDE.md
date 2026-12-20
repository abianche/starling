# Game

The Flame side of Starling: draws the pet's room and, later, runs each minigame. It owns the camera that keeps the pixel art crisp and the router that switches between scenes. It decides no game rules.

## Flows

- Start: `main.dart` shows `StarlingGame` in a `RiverpodAwareGameWidget` inside the app's `ProviderScope`, with the placeholder overlay active → the game adds its router to the world → the router opens the room.
- App state: a component with `RiverpodComponentMixin` registers `ref.listen` through `addToGameWidgetBuild` before `super.onMount`, then reads the current value. Today only the room does this, mirroring the pet's Fullness as a placeholder.
- Resize (window, rotation on iPad, moving to a monitor with another pixel density): the viewport picks the largest whole scale that fits, in physical pixels, re-centres the game and zooms the camera to that scale.

## Rules and edge cases

- The world is 180×320 game pixels with the origin at the top-left, whatever the screen.
- Each game pixel is a whole number of physical pixels, never below 1. The space left over is a black letterbox, and the game's top-left corner sits on a whole physical pixel.
- The scale counts physical pixels, so a phone at a fractional pixel ratio (e.g. 2.625) still gets an even grid.
- Sprites draw with no smoothing (`FilterQuality.none`, `Paint`'s default). Flame's parallax defaults to `low`, so a parallax needs `none` passed in.
- Every Android device (tablets and foldables too) and iPhones are locked to portrait; newer Android versions ignore the lock on large screens. iPad keeps every orientation, which multitasking requires, and desktop windows resize freely; both letterbox.
- Every scene is a route of one `RouterComponent`: the room is the initial route, and each minigame will be its own route.
- The game owns only what is on screen (positions, animation, physics, a minigame's running score). Pet state lives in providers in `lib/state/` (see [ARCHITECTURE.md](../../docs/ARCHITECTURE.md) › State).
- Widget tests that load the game wrap it in a `ProviderScope` and a `RiverpodAwareGameWidget` (a plain `GameWidget` crashes the Riverpod mixin), find it by that exact type, run it in `tester.runAsync` and use `pump`, not `pumpAndSettle`, because the game loop never settles.

## Why

- Components use `ref.listen`, not `ref.watch`: a watch rebuilds the whole `GameWidget` on each change.
- Flame's own fixed-resolution viewport scales by fractions, which makes some game pixels wider than others. See the [decisions log](../../docs/DECISIONS.md) for the resolution and orientation.
