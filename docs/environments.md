# Development and production setup

Starling has no backend and no runtime configuration. The two flavors, `development` and `production`, only give builds distinct app IDs and names, so a development build never touches a real pet. They exist on every platform, and a desktop build without `--flavor` fails.

Run development on a phone or simulator:

```sh
flutter run --flavor development
```

Run on desktop:

```sh
flutter run -d macos --flavor development   # or windows, linux
```

Build production:

```sh
flutter build appbundle --flavor production
flutter build ipa --flavor production
```

## Versioning

`version:` in `pubspec.yaml` is the only source, as `<versionName>+<build number>`. The version name is semver (`MAJOR.MINOR.PATCH`). The build number (Android `versionCode`, iOS `CFBundleVersion`) is one integer shared by all platforms, raised by one for every store upload and never reused.

## Android

Gradle flavors are `development` (`com.althenos.starling.dev`, "Starling Dev") and `production` (`com.althenos.starling`, "Starling").

### Release signing

Signing is local only. Development builds use the debug key. A production release is signed with the upload key (Google Play App Signing holds the app signing key):

- The upload keystore lives outside the repo, on the maintainer's machine; its passwords and a backup of the `.jks` are in the maintainer's password manager.
- `android/key.properties` (gitignored, never committed) points Gradle at it:

  ```properties
  storeFile=/absolute/path/to/upload-keystore.jks
  storePassword=...
  keyAlias=upload
  keyPassword=...
  ```

- Building a production release without `android/key.properties` fails; there is no debug-key fallback.

Verify a signed bundle: the SHA-256 printed by

```sh
keytool -printcert -jarfile build/app/outputs/bundle/productionRelease/app-production-release.aab
```

must match the one from `keytool -list -v -keystore <keystore> -alias upload`, and the owner must not be `CN=Android Debug`.

### Upload with fastlane

The `alpha` lane in `android/fastlane/` builds the production bundle, then uploads it and its release notes to Play closed testing. It runs locally only. Setup on a new machine:

- `bundle install` in `android/` (commit the `Gemfile.lock` it creates the first time).
- The Play service-account JSON key lives outside the repo, with a backup in the maintainer's password manager. To create one, follow fastlane's [supply setup](https://docs.fastlane.tools/actions/supply/#setup) and let the account release to testing tracks, on Starling only.
- `android/fastlane/.env` (gitignored, never committed) points fastlane at it:

  ```properties
  SUPPLY_JSON_KEY=/absolute/path/to/play-key.json
  ```

The release notes are in `android/fastlane/metadata/android/<language>/changelogs/<build number>.txt` (`en-US` and `it-IT`), at most 500 characters each. The lane stops if a language has none for the build number in `pubspec.yaml`.

The lane stops unless the repo is on `main` with no uncommitted changes. Run in `android/`:

```sh
SUPPLY_VALIDATE_ONLY=true bundle exec fastlane alpha  # checks the upload with Play, publishes nothing
bundle exec fastlane alpha                            # releases to the closed testers
```

The Play app must exist in Play Console, with one bundle uploaded by hand, before the Play API accepts uploads.

## iOS

Xcode schemes are `development` (`com.althenos.starling.dev`, "Starling Dev") and `production` (`com.althenos.starling`, "Starling"), each with Debug, Release and Profile configurations (`Debug-development`, `Release-production`, ...). Bundle ID and display name are set per configuration in the Runner target.

### Release signing

Signing is local only and automatic: the project sets the team (`DEVELOPMENT_TEAM`, not a secret) and Xcode manages the App IDs, certificates and provisioning profiles. Distribution uses Apple's cloud-managed certificate, so there is no private key or profile to store, and none is ever committed.

On a new machine, sign in under Xcode › Settings › Accounts with an account of that team, then run `flutter build ipa --flavor production`. The exported `build/ios/ipa/starling.ipa` is signed for distribution.

Verify it: in `build/ios/ipa/DistributionSummary.plist`, the certificate type must be `Cloud Managed Apple Distribution`, the profile `iOS Team Store Provisioning Profile: com.althenos.starling`, `get-task-allow` false, and the version and build number those in `pubspec.yaml`.

### Upload to TestFlight

The `beta` lane in `ios/fastlane/` builds the production IPA and uploads it to TestFlight. It runs locally only, and stops before building unless the repo is on `main` with no uncommitted changes. Setup on a new machine, besides the signing above:

- `bundle install` in `ios/` (commit the `Gemfile.lock` it creates the first time).
- The App Store Connect API key (`.p8`) lives outside the repo, with a backup in the maintainer's password manager. It only uploads; signing uses the Xcode account. To create one, add a team key with the App Manager role in App Store Connect › Users and Access › Integrations. Apple lets you download it only once.
- `ios/fastlane/.env` (gitignored, never committed) holds its path and IDs:

  ```properties
  APP_STORE_CONNECT_API_KEY_KEY_ID=...
  APP_STORE_CONNECT_API_KEY_ISSUER_ID=...
  APP_STORE_CONNECT_API_KEY_KEY_FILEPATH=/absolute/path/to/AuthKey_XXXXXXXXXX.p8
  ```

Run in `ios/`:

```sh
bundle exec fastlane beta
```

## Desktop

macOS, Windows and Linux are built with `flutter build macos|windows|linux --flavor production`. There is no store upload for them yet.

Flutter can't cross-compile desktop apps, so the `Desktop builds` workflow builds unsigned production releases on GitHub runners on every push to `main`, or on demand from Actions › Desktop builds › Run workflow. Download them from the run's Artifacts section:

- `starling-windows-x64`: the `Release` folder; run `starling.exe`. It also runs on Windows on ARM through emulation.
- `starling-linux-x64` and `starling-linux-arm64`: `bundle/` in a `.tar.gz`; run `bundle/starling`. It needs a graphical session with GTK 3.
- `starling-macos`: `starling.app` in a `.zip`. It is not notarized, so macOS blocks it until you run `xattr -dr com.apple.quarantine starling.app`.

- **macOS:** `development` (`com.althenos.starling.dev`, "Starling Dev") and `production` (`com.althenos.starling`, "Starling"), as Xcode schemes and `<Mode>-<flavor>` build configurations. The name is `CFBundleDisplayName`.
- **Linux:** `linux/CMakeLists.txt` sets the GTK `APPLICATION_ID` (same IDs) and the window title per flavor. `BINARY_NAME` stays unchanged, or `flutter run` cannot find the binary.
- **Windows:** `windows/CMakeLists.txt` sets the window title and the `ProductName` in `Runner.rc` per flavor ("Starling Dev" / "Starling"). The product name decides the app data folder.
