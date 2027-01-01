# Sprite script

Generates PNGs, which are committed; the app never runs this script:

- the game's 16-pixel items and icons, into `assets/images/items/`;
- the pet's room by day and by night, at 4 pixels per dot, into `assets/images/room/`;
- the minigames' backgrounds, at 4 pixels per dot, and their keys, notes, rope and drum, into `assets/images/minigames/`;
- the app icon in every size, into the Android resources (`android/app/src/main/res/`) and the iOS asset catalog (`ios/Runner/Assets.xcassets/`). Development builds have their own, with a "DEV" band, in `android/app/src/development/res/` and `AppIcon-development`;
- the store art: the Google Play icon and feature graphic, into `android/fastlane/metadata/android/*/images/`, and the App Store header and search results art, into `docs/store/` ([sizes](../../docs/store/listing.md#art)).

The creature and its egg aren't exported: the app draws them while it runs, with the code in [`lib/art/`](../../lib/art/CLAUDE.md).

Run it from the repository root after changing anything here, and commit the PNGs it writes:

```sh
dart run tool/sprites/export.dart
```

`flutter test test/tool/sprites_test.dart` fails if a committed PNG differs from what the script draws, or if a file is missing or left over.

## Files

- `items.dart`: the items and icons (apple, pear, pebble, coin, drop, ball, moon, bowl, sparkle, basket, heart, z).
- `room.dart`: the room. Its wall and floor colours are also in `lib/game/room/room_colors.dart`, for what surrounds the game.
- `minigames.dart`: the minigames' art, apart from what falls in Catch and its basket, which are items. The colours the backgrounds end with at the bottom are also in `lib/game/minigames/minigame_colors.dart`, for the navigation bar.
- `scene.dart`: helpers for the backgrounds.
- `app_icon.dart`: the app icon, its sizes and the scaling to them.
- `store_art.dart`: the store art.
- `catalog.dart`: every exported PNG and the file it goes to.
- `png.dart`: a dependency-free PNG writer, and the reader the test uses.

The pixel helpers come from `lib/art/`. The script uses only the Dart SDK, so the app's `pubspec.yaml` gets no tooling dependency.
