# Development and production setup

Starling has no backend and no runtime configuration. The two flavors, `development` and `production`, only give builds distinct app IDs, names and icons (development's has a "DEV" band), so a development build never touches a real pet. They exist on Android and iOS, the only platforms.

Run development on a phone or simulator:

```sh
flutter run --flavor development
```

Build production:

```sh
flutter build appbundle --flavor production
flutter build ipa --flavor production
```

## Versioning

`version:` in `pubspec.yaml` is the only source, as `<versionName>+<build number>`. The version name is semver (`MAJOR.MINOR.PATCH`). The build number (Android `versionCode`, iOS `CFBundleVersion`) is one integer shared by both platforms, raised by one for every store upload and never reused.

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

The `alpha` lane in `android/fastlane/` builds the production bundle, then uploads it and its release notes to Play closed testing, and tags the commit as `<version>+<build>-android`. It runs locally only. Setup on a new machine:

- `bundle install` in `android/`.
- The Play service-account JSON key lives outside the repo, with a backup in the maintainer's password manager. To create one, follow fastlane's [supply setup](https://docs.fastlane.tools/actions/supply/#setup) and let the account release to testing tracks and to production and manage the store presence, on Starling only.
- `android/fastlane/.env` (gitignored, never committed) points fastlane at it:

  ```properties
  SUPPLY_JSON_KEY=/absolute/path/to/play-key.json
  ```

The release notes are in `android/fastlane/metadata/android/<language>/changelogs/<build number>.txt`, at most 500 characters each, about what Android users will notice. The lane stops if English or Italian has none for the build number in `pubspec.yaml`, or if that build is already tagged.

The lane stops unless the repo is on `main` with no uncommitted changes. Run in `android/`:

```sh
SUPPLY_VALIDATE_ONLY=true bundle exec fastlane alpha  # checks the upload with Play, publishes nothing
bundle exec fastlane alpha                            # releases to the closed testers
```

The `beta` lane promotes the build number in `pubspec.yaml` from closed to open testing with its release notes, without building or uploading a bundle, and leaves the store listing alone. It stops without changing anything if that build is not the current closed testing release, or unless the repo is on `main` with no uncommitted changes. Run in `android/`:

```sh
SUPPLY_VALIDATE_ONLY=true bundle exec fastlane beta  # checks the promotion with Play, publishes nothing
bundle exec fastlane beta                            # releases to the open testers
```

The `production` lane promotes the same build from open testing to production, with the same checks, and stops if the build is already there. Everyone gets it at once; there is no staged rollout. Run in `android/`; `SUPPLY_VALIDATE_ONLY=true` works here too:

```sh
bundle exec fastlane production  # releases to everyone
```

### Play store listing

`android/fastlane/metadata/android/` is the only source of the Play title, descriptions, icon, feature graphic and screenshots, in `en-US` and `it-IT`. Change them there, not in Play Console: the next upload overwrites it. The icon and feature graphic are drawn by the [sprite script](../tool/sprites/README.md). There are no [screenshots](store/listing.md#screenshots) yet; until there are, the lane leaves those in Play Console alone.

The `listing` lane uploads them without a bundle. It needs the same setup as above and a release in closed testing, which fastlane looks up first. A new app also needs its first bundle uploaded by hand in Play Console before the Play API accepts anything. Run in `android/`:

```sh
SUPPLY_VALIDATE_ONLY=true bundle exec fastlane listing  # checks the listing with Play, publishes nothing
bundle exec fastlane listing                            # updates the listing in both languages
```

## iOS

Xcode schemes are `development` (`com.althenos.starling.dev`, "Starling Dev") and `production` (`com.althenos.starling`, "Starling"), each with Debug, Release and Profile configurations (`Debug-development`, `Release-production`, ...). Bundle ID, display name and icon are set per configuration in the Runner target.

### Release signing

Signing is local only and automatic: the project sets the team (`DEVELOPMENT_TEAM`, not a secret) and Xcode manages the App IDs, certificates and provisioning profiles. Distribution uses Apple's cloud-managed certificate, so there is no private key or profile to store, and none is ever committed.

On a new machine, sign in under Xcode › Settings › Accounts with an account of that team, then run `flutter build ipa --flavor production`. The exported `build/ios/ipa/starling.ipa` is signed for distribution.

Verify it: in `build/ios/ipa/DistributionSummary.plist`, the certificate type must be `Cloud Managed Apple Distribution`, the profile `iOS Team Store Provisioning Profile: com.althenos.starling`, `get-task-allow` false, and the version and build number those in `pubspec.yaml`.

### Upload to TestFlight

The `beta` lane in `ios/fastlane/` builds the production IPA, uploads it to TestFlight with its release notes as "What to Test", waits until Apple has processed it and tags the commit as `<version>+<build>-ios`. It runs locally only, and stops before building unless the repo is on `main` with no uncommitted changes, the build has release notes and it isn't tagged yet. Setup on a new machine, besides the signing above:

- `bundle install` in `ios/`.
- The App Store Connect API key (`.p8`) lives outside the repo, with a backup in the maintainer's password manager. It only uploads; signing uses the Xcode account. To create one, add a team key with the App Manager role in App Store Connect › Users and Access › Integrations. Apple lets you download it only once.
- `ios/fastlane/.env` (gitignored, never committed) holds its path and IDs:

  ```properties
  APP_STORE_CONNECT_API_KEY_KEY_ID=...
  APP_STORE_CONNECT_API_KEY_ISSUER_ID=...
  APP_STORE_CONNECT_API_KEY_KEY_FILEPATH=/absolute/path/to/AuthKey_XXXXXXXXXX.p8
  ```

The release notes are in `ios/fastlane/release_notes/<language>/<build number>.txt`, in `en-US` and `it`, about what iPhone and iPad users will notice. The `submit` lane uses the same file for "What's New", which Apple doesn't take on an app's first version, so fastlane skips it then.

Run in `ios/`:

```sh
bundle exec fastlane beta
```

The `external` lane sends the build in `pubspec.yaml`, already on TestFlight, to the external group "Close friends" (`EXTERNAL_GROUP` in the Fastfile; create it in TestFlight first) without building again, and notifies them. Apple may review the build first. It stops unless the repo is on `main` with no uncommitted changes and TestFlight has processed the build. Run in `ios/`:

```sh
bundle exec fastlane external
```

### Submit and release

The `submit` lane sends the build in `pubspec.yaml` to review: it uploads the listing text and "What's New" to the version, selects the build and submits it, with manual release. It opens a preview and continues only after you confirm. It needs a clean `main` and a build that TestFlight has processed, and stops if a version is already submitted. After a rejection, run `withdraw` first: Apple keeps the rejected submission open, and a new one can't start beside it. Screenshots come from the `listing` lane, so run that first if they changed.

Nothing reaches users until `release`, and then everyone gets it at once; there is no phased release. Run in `ios/`:

```sh
bundle exec fastlane submit    # sends the version to review
bundle exec fastlane withdraw  # takes the version out of review
bundle exec fastlane release   # releases the approved version to everyone
```

### App Store listing

`ios/fastlane/metadata/` and `ios/fastlane/screenshots/` are the only source of the App Store name, subtitle, promotional text, keywords, URLs, copyright and screenshots, in `en-US` and `it` (`default` is for both). The description is Play's `full_description.txt`. The category and its two subcategories are in `metadata/primary_*.txt` and the age rating answers are in `ios/fastlane/age_rating.json`. Change them there, not in App Store Connect: the next upload overwrites it.

The `listing` lane uploads them without a build and never submits for review. It needs the same setup as above, except signing. It writes to the version in `pubspec.yaml`: the version being prepared in App Store Connect is renamed to it, or a new one is created, so it must not be released yet. Run it before submitting the version for review: while a version is submitted and not yet released, the lane stops without changing anything, until you remove it from review or it is released. It also sets the version to manual release and turns off phased release. There are no [screenshots](store/listing.md#screenshots) yet; until there are, the lane leaves those in App Store Connect alone. A screenshot that App Store Connect fails to create is retried after 2 minutes. "What's New" is uploaded by `submit`.

Run in `ios/`; it opens a preview and uploads only after you confirm:

```sh
bundle exec fastlane listing
```

The `art` lane replaces the [header and search results art](store/listing.md#art) in both languages. Like `listing`, it renames the version being prepared to the one in `pubspec.yaml`, or creates it, so that version must not be released yet, and it stops while a version is submitted. It opens no preview. Run it only when the art changed: each run adds new copies to Apple's asset library.

```sh
bundle exec fastlane art
```
