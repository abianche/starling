# Security Policy

## Supported versions

Starling is in early development. Only the latest code on `main` receives security fixes.

## Reporting a vulnerability

Please do not open a public issue for security problems.

Report vulnerabilities privately through GitHub: go to the [Security tab](https://github.com/abianche/starling/security) and select **Report a vulnerability**.

Include what you found, steps to reproduce it, and the impact you expect. You will receive an acknowledgement within a few days, and we will keep you updated until the issue is resolved.

## Scope

In scope:

- The Starling Flutter app (Android, iOS, macOS, Windows and Linux)
- The GitHub Actions workflows in this repository

Especially relevant: anything that lets another app or person read or change the save on the device, or that sends data off the device. Changing the device clock is handled by the game rules, not treated as a vulnerability (see [GAME_DESIGN.md](docs/GAME_DESIGN.md)).

Out of scope: vulnerabilities in third-party services (Apple, Google, Microsoft) themselves; report those to the respective vendor.
