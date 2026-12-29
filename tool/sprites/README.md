# Sprite script

Generates the game's 16-pixel items and icons and exports them as PNGs into `assets/images/items/`. The exported PNGs are committed; the app only loads them and never runs this script.

The creature and its egg aren't exported: the app draws them while it runs, with the code in [`lib/art/`](../../lib/art/CLAUDE.md).

Run it from the repository root after changing anything here, and commit the PNGs it writes:

```sh
dart run tool/sprites/export.dart
```

`flutter test test/tool/sprites_test.dart` fails if a committed PNG differs from what the script draws, or if a file is missing or left over.

## Files

- `items.dart`: the items and icons (apple, pear, pebble, coin, drop, ball, moon, bowl, sparkle, basket).
- `catalog.dart`: every exported sprite and the file it goes to.
- `png.dart`: a dependency-free RGBA PNG writer, and the reader the test uses.

The pixel helpers come from `lib/art/`. The script uses only the Dart SDK, so the app's `pubspec.yaml` gets no tooling dependency.
