fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## Android

### android alpha

```sh
[bundle exec] fastlane android alpha
```

Build the production bundle, upload it and its release notes to Play closed testing, and tag the commit

### android beta

```sh
[bundle exec] fastlane android beta
```

Promote the closed testing release and its release notes to Play open testing

### android production

```sh
[bundle exec] fastlane android production
```

Promote the open testing release and its release notes to production, for everyone

### android listing

```sh
[bundle exec] fastlane android listing
```

Upload the Play store listing: text, images and any screenshots

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
