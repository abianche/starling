# Store listing

The Google Play listing is in `android/fastlane/metadata/android/`, one folder per language, and is uploaded [with fastlane](../environments.md#play-store-listing). The App Store one is in `ios/fastlane/`, also uploaded [with fastlane](../environments.md#app-store-listing), and shares its description with Play.

Both share the privacy policy URL, https://althenos.com/starling/privacy/.

## Text

- Describe only what the game does today, not what the [game design](../GAME_DESIGN.md) plans.
- Don't write "for kids" or "for children" in the App Store text: Apple [keeps those words](https://developer.apple.com/app-store/review/guidelines/#accurate-metadata) for apps in its Kids category.
- Never use the Tamagotchi name, keywords included.

| Text | Most characters |
| --- | --- |
| Play title, App Store name and subtitle | 30 each |
| Play short description | 80 |
| Description | 4000 |
| App Store promotional text | 170 |
| App Store keywords | 100, split by commas without spaces |
| Play release notes | 500 |

## Art

Drawn by the [sprite script](../../tool/sprites/README.md), the same for both languages, as RGB PNGs without alpha.

| File | Size in pixels | Store slot |
| --- | --- | --- |
| `images/icon.png` | 512×512 | Play icon |
| `images/featureGraphic.png` | 1024×500 | Play feature graphic |
| `docs/store/app-store-header.png` | 5244×2950 | App Store product page header |
| `docs/store/app-store-search.png` | 3840×2560 | App Store search results |

The App Store art is uploaded [with the `art` lane](../environments.md#app-store-listing). The App Store crops it per device and orientation, so the content stays small and centred; check it with Preview in App Store Connect.

## Screenshots

Not made yet, and both stores need them before a public release. The `listing` lanes upload them once they are in these folders:

- App Store: `ios/fastlane/screenshots/<language>/` (`en-US`, `it`)
- Play: `phoneScreenshots/`, `sevenInchScreenshots/` and `tenInchScreenshots/` in `images/` in each language's metadata folder

Check the sizes against [Apple's](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/) and [Google's](https://support.google.com/googleplay/android-developer/answer/9866151) current requirements.
