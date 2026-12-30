# Store privacy forms

Drafted answers, filled in by hand in both consoles. Check them again whenever a dependency, permission or data flow changes.

## Google Play: Data safety

| Question | Answer |
|----------|--------|
| Does your app collect or share any of the required user data types? | **No** |
| Privacy policy URL | https://althenos.com/starling/privacy/ |

With "No", there are no data types to declare. The form and the policy are still required.

## Google Play: other declarations

| Question | Answer |
|----------|--------|
| Ads | No |
| App access | Everything is available without an account or special access |
| Content rating | Game; no violence, fear, sexual content, bad language, drugs or gambling; no contact between users, shared location or purchases |
| Target age groups | **Not decided.** Any group under 13 puts the game under Play's [Families policy](https://support.google.com/googleplay/android-developer/answer/9893335) |

## Apple: App Privacy

| Question | Answer |
|----------|--------|
| Do you or your third-party partners collect data from this app? | **No** (shown as "Data Not Collected") |
| Privacy Policy URL | https://althenos.com/starling/privacy/ |
| Tracking | None |

The age rating answers are in `ios/fastlane/age_rating.json`, uploaded by the `listing` lane. Whether to also join Apple's Kids category is **not decided**.

## Why

Both stores count data as collected only when it is sent off the device; data processed only on the device is not disclosed ([Google](https://support.google.com/googleplay/android-developer/answer/10787469), [Apple](https://developer.apple.com/app-store/app-privacy-details/)).

- The game has no accounts, servers, analytics, ads or crash reporting.
- On Android, only debug and profile builds ask for `INTERNET`; the main manifest and the plugins don't. A release asks for `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED` and `VIBRATE`, all for the reminder, plus the app's own internal receiver permission.
- The accelerometer is read only during Catch, and its readings are never stored.
- OS backups, which can include the save ([#74](https://github.com/abianche/starling/issues/74)), are not collection by our reading, because the developer never receives them. Update the privacy policy when #74 is decided.
