# Fastlane lanes

The lanes are defined in [android/fastlane/Fastfile](android/fastlane/Fastfile) and [ios/fastlane/Fastfile](ios/fastlane/Fastfile). They are the same as [Laternote's](https://github.com/abianche/laternote/blob/main/FASTLANE.md), without `screenshots`, which Starling doesn't have yet. Update this file when they change.

## Public lanes

| Stage | Android lane | iOS lane | Same? |
|---|---|---|---|
| Upload store listing | `listing`: text, images, any screenshots | `listing`: text, any screenshots, category, age rating | ✅ **Same job**; iOS refuses if a version is already submitted |
| Upload header and search art | none (`listing` uploads the feature graphic) | `art` | ❌ iOS only |
| Build, upload to testers, tag the commit | `alpha`: Play closed testing | `beta`: TestFlight | ✅ **Same job, different name** |
| Give that build to wider testers, no rebuild | `beta`: promotes closed to open testing | `external`: sends to the "Close friends" TestFlight group | 🟡 **Closest match**: Play open testing is public, "Close friends" is one group |
| Send to production | `production`: promotes open testing to everyone | `submit`: sends the build to App Review | 🟡 **Partial**: `production` covers `submit` and `release` in one step |
| Release after approval | none (part of `production`) | `release` | 🟡 See above |
| Cancel a review | none | `withdraw` | ❌ iOS only |

**Watch out for `beta`:** on iOS it builds and uploads a new build; on Android it only promotes the one already in closed testing. The iOS equivalent of Android's `beta` is `external`.

## Order of a full release

- **Android:** `alpha` → `beta` → `production`. Each promotion requires the build to be the current release in the previous track.
- **iOS:** `beta` → `external` (optional) → `submit` → `release`. `submit` doesn't check that `external` ran.

## Private helper lanes

Called by other lanes, not run directly.

| Helper | Android | iOS | Same? |
|---|---|---|---|
| Stop if the build is already tagged | `ensure_new_tag` | `ensure_new_tag` | ✅ **Identical code**; tags end in `-android` or `-ios` |
| Tag the commit and push the tag | `tag_upload` | `tag_upload` | ✅ **Same**, apart from the platform name |
| Require release notes | `ensure_release_notes` | none (the `release_notes` Ruby method does it) | 🟡 Same check, done differently |
| Promote between tracks | `promote` | none | ❌ Android only |
| Stop if a version is already submitted | none | `ensure_no_submitted_version` | ❌ iOS only |
