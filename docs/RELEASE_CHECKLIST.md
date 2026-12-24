# Release checklist

Do the steps in order. Fix this file in a PR whenever a release shows it is wrong or missing something.

## Android

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR, with the `bump-version` skill.
- [ ] The build number has never been uploaded to a store.
- [ ] The same PR adds the release notes for that build number in English and Italian ([where](environments.md#upload-with-fastlane)).

### 2. Signed build

- [ ] **Stop here for a store release while [#114](https://github.com/abianche/starling/issues/114) is open:** production builds still have the debug tools. Only testers may get such a build; never promote it or submit it for review.
- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`); it is the one to tag.
- [ ] `android/key.properties` points at the upload keystore ([setup](environments.md#release-signing)).
- [ ] Build and verify the signature ([how](environments.md#release-signing)):

  ```sh
  flutter clean && flutter pub get && flutter build appbundle --flavor production
  ```

### 3. Store

- [ ] Title, descriptions and screenshots in Play Console match the game, in English and Italian.
- [ ] Data safety says no data is collected or shared, and the manifest asks only for the permissions the game needs.
- [ ] Content rating and target audience are set; the audience includes kids, so check Play's Families policy.

### 4. Submission

- [ ] Upload the AAB and its release notes to closed testing, still on a clean `main` at the commit from step 2 ([setup](environments.md#upload-with-fastlane)):

  ```sh
  cd android && bundle exec fastlane alpha
  ```

- [ ] Install it from Play on a device and check: hatching, care actions, a minigame, a notification, closing and reopening (catch-up), and the game in Italian. For an update, install over the previous release and check that the pet is still there.
- [ ] Promote the same build to production and send it for review.

If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] Tag the commit from step 2 as `<version>+<build>-android` and push it, with the `tag-android` skill.

## iOS

Follows Flutter's [iOS release guide](https://docs.flutter.dev/deployment/ios). Needs Xcode signed in to the team ([setup](environments.md#release-signing-1)).

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR, with the `bump-version` skill.
- [ ] The build number has never been uploaded to App Store Connect.

### 2. Build and upload

- [ ] **Stop here for a store release while [#114](https://github.com/abianche/starling/issues/114) is open:** production builds still have the debug tools. Only testers may get such a build; never promote it or submit it for review.
- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`); it is the one to tag.
- [ ] First release only: the App ID `com.althenos.starling` exists (Xcode registers it) and an App Store Connect app record uses it.
- [ ] Build the IPA and upload it to TestFlight ([setup](environments.md#upload-to-testflight)), then verify `build/ios/ipa/DistributionSummary.plist`:

  ```sh
  cd ios && bundle exec fastlane beta
  ```

### 3. Store

- [ ] Name, subtitle, description, keywords and screenshots match the game, in English and Italian.
- [ ] App Privacy says no data is collected; age rating is set.

### 4. Submission

- [ ] Install it from TestFlight on a device and run the same checks as Android step 4.
- [ ] Select the build in the version, add "What's New" in English and Italian (not on the first release), and submit for review with manual release.

### 5. Tagging

- [ ] Tag the commit from step 2 as `<version>+<build>-ios` and push it, with the `tag-ios` skill. Each platform has its own tag.
