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
- [ ] Note the commit (`git rev-parse HEAD`), to check the tag in step 5.
- [ ] `android/key.properties` points at the upload keystore ([setup](environments.md#release-signing)).
- [ ] Build and verify the signature ([how](environments.md#release-signing)):

  ```sh
  flutter clean && flutter pub get && flutter build appbundle --flavor production
  ```

### 3. Store

- [ ] The text and art in `android/fastlane/metadata/android/` still match the game, in English and Italian ([limits and sizes](store/listing.md)), and there are screenshots.
- [ ] If the listing changed since the last upload, upload it ([setup](environments.md#play-store-listing)) and check both languages in Play Console. On the first release, do this after the closed testing upload in step 4:

  ```sh
  cd android && bundle exec fastlane listing
  ```

- [ ] Contact email, category and privacy policy URL are set, and the URL loads.
- [ ] Data safety and the other "App content" declarations match [privacy-forms.md](store/privacy-forms.md), and the release manifest still has only the permissions listed there:

  ```sh
  grep uses-permission -A1 build/app/intermediates/merged_manifests/productionRelease/processProductionReleaseManifest/AndroidManifest.xml
  ```

- [ ] The target age groups are set; if they include children, the game meets Play's Families policy.

### 4. Submission

- [ ] Upload the AAB and its release notes to closed testing, still on a clean `main` at the commit from step 2 ([setup](environments.md#upload-with-fastlane)):

  ```sh
  cd android && bundle exec fastlane alpha
  ```

- [ ] Install it from Play on a device and check: hatching, care actions, a minigame, a notification, closing and reopening (catch-up), and the game in Italian. For an update, install over the previous release and check that the pet is still there.
- [ ] Personal developer accounts created after 13 November 2023, first release only: run a [closed test](https://support.google.com/googleplay/android-developer/answer/14151465) with at least 12 testers opted in for 14 days in a row, then apply for production access.
- [ ] Promote the same build to open testing, then to production, which also sends it for review ([how](environments.md#upload-with-fastlane)). Open testing is public, so [#114](https://github.com/abianche/starling/issues/114) blocks it too:

  ```sh
  cd android && bundle exec fastlane beta
  cd android && bundle exec fastlane production
  ```

If any build is rejected or needs a fix after upload, start again from step 1 with a new build number.

### 5. Tagging

- [ ] The `alpha` lane tagged the commit from step 2 as `<version>+<build>-android` and pushed the tag. If the upload worked but the tag is missing, use the `tag-android` skill, or `git push origin <tag>` if only the push failed.

## iOS

Follows Flutter's [iOS release guide](https://docs.flutter.dev/deployment/ios). Needs Xcode signed in to the team ([setup](environments.md#release-signing-1)).

### 1. Version bump

- [ ] Set `version:` in `pubspec.yaml` ([scheme](environments.md#versioning)) and merge it through its own issue and PR, with the `bump-version` skill.
- [ ] The build number has never been uploaded to App Store Connect.
- [ ] The same PR adds the release notes for that build number in English and Italian ([where](environments.md#upload-to-testflight)).

### 2. Build and upload

- [ ] **Stop here for a store release while [#114](https://github.com/abianche/starling/issues/114) is open:** production builds still have the debug tools. Only testers may get such a build; never promote it or submit it for review.
- [ ] `git switch main && git pull`; `git status` is clean and CI is green on that commit.
- [ ] Note the commit (`git rev-parse HEAD`), to check the tag in step 5.
- [ ] First release only: the App ID `com.althenos.starling` exists (Xcode registers it) and an App Store Connect app record uses it.
- [ ] Build the IPA and upload it to TestFlight ([setup](environments.md#upload-to-testflight)), then verify `build/ios/ipa/DistributionSummary.plist`:

  ```sh
  cd ios && bundle exec fastlane beta
  ```

### 3. Store

- [ ] The text in `ios/fastlane/metadata/` still matches the game, in English and Italian ([limits](store/listing.md)), and there are screenshots.
- [ ] Before submitting for review, upload the listing ([setup](environments.md#app-store-listing)) and check both languages in App Store Connect:

  ```sh
  cd ios && bundle exec fastlane listing
  ```

- [ ] If the [header or search results art](store/listing.md#art) changed, upload it with `bundle exec fastlane art`.
- [ ] The answers in `ios/fastlane/age_rating.json` still match the game; the support and privacy policy URLs load.
- [ ] App Privacy matches [privacy-forms.md](store/privacy-forms.md).
- [ ] Pricing and Availability are set.

### 4. Submission

- [ ] Install it from TestFlight on a device and run the same checks as Android step 4.
- [ ] Optional: send the same build to the external testers ([how](environments.md#upload-to-testflight)):

  ```sh
  cd ios && bundle exec fastlane external
  ```

- [ ] Submit the build for review with its text, "What's New" and manual release ([how](environments.md#submit-and-release)):

  ```sh
  cd ios && bundle exec fastlane submit
  ```

- [ ] After approval, release it and install the App Store version:

  ```sh
  cd ios && bundle exec fastlane release
  ```

### 5. Tagging

- [ ] The `beta` lane tagged the commit from step 2 as `<version>+<build>-ios` and pushed the tag. If the upload worked but the tag is missing, use the `tag-ios` skill, or `git push origin <tag>` if only the push failed. Each platform has its own tag.
