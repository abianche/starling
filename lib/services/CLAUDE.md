# Services

Wraps the platform services the game uses. Today that is local notifications, for the one reminder that a need will soon want the player, and motion, for minigames played by tilting the device. It decides nothing about when or what to remind; `lib/state/` gives it a text and a time.

## Flows

- Set up: the notification plugin is initialised on first use, which is only after the player says yes to reminders.
- Permission: asking shows the system's prompt on iOS and on Android 13 and later; older Android versions need none.
- Schedule and cancel: there is one notification with a fixed identity. Cancelling removes it whether it's still scheduled or already shown.
- Motion: gives the accelerometer's readings, gravity included, while someone listens, and keeps the screen on when asked.

## Rules and edge cases

- On Android the time is inexact, so a reminder can come some minutes late. It survives a reboot and an app update.
- Without permission the system shows nothing and no error is raised.
- iOS shows nothing while the game is open; Android does.
- The accelerometer's axes belong to the device and don't turn with the screen. Android and iOS readings have the same signs.
- The accelerometer needs no permission and shows no prompt. iOS still wants a motion usage text in the app, because the plugin can also read the barometer.

## Why

- Inexact time needs no exact alarm permission, and a reminder doesn't need the precise minute.
- The time is passed on as an instant, so no time zone data is loaded.
- Keeping the screen on is part of motion because a player who only tilts the device never touches it, so the screen would switch off.

## Related

- [lib/state](../state/CLAUDE.md): schedules the reminder after each save and asks the player about it.
- [lib/game](../game/CLAUDE.md): Catch, which can be played by tilting.
- [Architecture](../../docs/ARCHITECTURE.md) › Notifications: the behaviour per platform.
