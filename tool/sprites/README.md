# Sprite script

Generates PNGs, which are committed; the app never runs this script:

- the game's 16-pixel items and icons, into `assets/images/items/`;
- the app icon in every size, into the Android resources (`android/app/src/main/res/`) and the iOS asset catalog (`ios/Runner/Assets.xcassets/`). Development builds have their own, with a "DEV" band, in `android/app/src/development/res/` and `AppIcon-development`.

The creature and its egg aren't exported: the app draws them while it runs, with the code in [`lib/art/`](../../lib/art/CLAUDE.md).

Run it from the repository root after changing anything here, and commit the PNGs it writes:

```sh
dart run tool/sprites/export.dart
```

`flutter test test/tool/sprites_test.dart` fails if a committed PNG differs from what the script draws, or if a file is missing or left over.

## Files

- `items.dart`: the items and icons (apple, pear, pebble, coin, drop, ball, moon, bowl, sparkle, basket).
- `app_icon.dart`: the app icon, its sizes and the scaling to them.
- `catalog.dart`: every exported PNG and the file it goes to.
- `png.dart`: a dependency-free PNG writer, and the reader the test uses.

The pixel helpers come from `lib/art/`. The script uses only the Dart SDK, so the app's `pubspec.yaml` gets no tooling dependency.
