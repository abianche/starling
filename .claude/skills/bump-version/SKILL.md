---
name: bump-version
description: Bump the Starling app version in pubspec.yaml locally. Use when asked to bump, raise, set or update the app version or build number for a release.
argument-hint: "[major|minor|patch|build|<x.y.z>]"
---

# Bump the app version

`version:` in `pubspec.yaml` is the only source of the version, as `<MAJOR.MINOR.PATCH>+<build>` (see `docs/environments.md` › Versioning).

Argument (`$ARGUMENTS`), default `patch`:

- `major` / `minor` / `patch`: raise that part, reset the lower parts to 0.
- `build`: keep the version name.
- `x.y.z`: set the version name to exactly that. It must be higher than the current one.

The build number always goes up by exactly one, whatever the argument.

This is a local change only: no GitHub issue, no branch, no commit, no PR.

## Steps

1. Read the current `version:` and compute the new one. Tell the user `old → new`.
2. Change only the `version:` line in `pubspec.yaml`. Nothing else.
3. Run `flutter pub get` and confirm `pubspec.lock` is unchanged.
4. Report `old → new`, and remind the user that an Android release needs Play release notes in English and Italian for the new build number (see `docs/environments.md` › Upload with fastlane). Leave committing to the user. Don't tag; tagging is in `docs/RELEASE_CHECKLIST.md`.
5. End with a one-line commit message in a code block, ready to copy, e.g. `chore(pubspec): bump version to 1.2.1+6`.
