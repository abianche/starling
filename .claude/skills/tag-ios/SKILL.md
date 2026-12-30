---
name: tag-ios
description: Tag the commit of an iOS build uploaded to TestFlight as <version>+<build>-ios and push the tag. Use when asked to tag, mark or record an iOS release after it is uploaded.
argument-hint: "[<commit>]"
---

# Tag an iOS release

Each store upload gets one annotated tag per platform, `<MAJOR.MINOR.PATCH>+<build>-ios` (e.g. `1.3.0+8-ios`), the form `update-changelog` reads. The tag marks the commit that was built and uploaded. See `docs/RELEASE_CHECKLIST.md` › iOS › 5. Tagging and `docs/environments.md` › Versioning.

The `beta` lane in `ios/fastlane/` tags its own upload. Use this skill only when the build reached TestFlight but the tag is missing.

Tags never move. If the tag already exists, stop.

Argument (`$ARGUMENTS`), default: the tip of `origin/main`. The commit to tag.

This tags and pushes. Nothing is committed.

## Steps

1. Run `git switch main && git pull`. `git status` must be clean. Resolve the commit: the argument, or `origin/main`. It must be an ancestor of `main`.
2. Read the version from `pubspec.yaml` at that commit, not from the working tree: `git show <commit>:pubspec.yaml`. Build the tag `<name>+<build>-ios`, where `<name>` is the part before `+` and `<build>` the part after.
3. Check CI is green on that commit: `gh run list --commit <commit>`. If it is not green or has not run, stop.
4. Check the tag is free, locally and on origin: `git rev-parse -q --verify refs/tags/<tag>` and `git ls-remote --tags origin refs/tags/<tag>`. If either finds it, stop and report.
5. Ask the user to confirm that this build (`<name>` and `<build>`) is uploaded to TestFlight. Stop unless they confirm.
6. Create and push the tag:

   ```sh
   git tag -a <tag> <commit> -m "Starling <name>+<build> iOS"
   git push origin <tag>
   ```

7. Report the tag, the commit and the tag's link on GitHub (`https://github.com/abianche/starling/releases/tag/<tag>`, with `+` written as `%2B`).

If the build is rejected or needs a fix, the next upload has a new build number and gets a new tag. Never delete or re-point a tag that was pushed.
