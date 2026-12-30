fastlane documentation
----

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

## iOS

### ios beta

```sh
[bundle exec] fastlane ios beta
```

Build the production IPA, upload it and its release notes to TestFlight, and tag the commit

### ios external

```sh
[bundle exec] fastlane ios external
```

Send the TestFlight build to the external testers, without a new build

### ios listing

```sh
[bundle exec] fastlane ios listing
```

Upload the App Store listing: text, any screenshots, category and age rating

### ios art

```sh
[bundle exec] fastlane ios art
```

Upload the App Store header and search results art

### ios submit

```sh
[bundle exec] fastlane ios submit
```

Submit the TestFlight build for review with its text and release notes

### ios withdraw

```sh
[bundle exec] fastlane ios withdraw
```

Take the submitted version out of review

### ios release

```sh
[bundle exec] fastlane ios release
```

Release the approved version on the App Store

----

This README.md is auto-generated and will be re-generated every time [_fastlane_](https://fastlane.tools) is run.

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).
