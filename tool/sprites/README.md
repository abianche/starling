# Sprite script

Generates the game's pixel-art sprites from parameters and exports them as PNGs into `assets/images/`. The exported PNGs are committed; the app only loads them and never runs this script.

Run it from the repository root after changing anything here, and commit the PNGs it writes:

```sh
dart run tool/sprites/export.dart
```

`flutter test test/tool/sprites_test.dart` fails if a committed PNG differs from what the script draws, or if a file is missing or left over.

## Files

- `creature.dart`: the 64×64 creature. Parameters: palette (the form's own, or an inherited tint), body width, head tufts, scruffy, glow, expression (idle, happy, sad, asleep, sick, look up).
- `egg.dart`: the 64×64 egg (`egg.png`).
- `items.dart`: 16-pixel items and icons (apple, pear, pebble, coin, drop, ball, moon, bowl, sparkle).
- `catalog.dart`: every exported sprite: stage, adult form, expression and tint, and the file it goes to. Add a row here to export a new sprite.
- `png.dart`: a dependency-free RGBA PNG writer, and the reader the test uses.

Creature files are named `<stage>_<form>[_<tint>]_<expression>.png`; the tint appears only when it isn't the form's own palette.

The script uses only the Dart SDK, so the app's `pubspec.yaml` gets no tooling dependency.
