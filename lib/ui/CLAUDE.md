# UI

The Flutter overlays shown over the Flame game (the need bars, the coin balance, the care buttons, the egg hint, the naming panel, the away note, the evolution announcement, the goodbye, the minigame menu, pause and results, the reminder offer, the save warning and the debug panel with its pet lab), and the screen shown instead of the game when the save can't be read. They are the only code that produces text, read the pet from its provider and forward the player's actions to it. They share one pixel-art theme so they look like part of the game.

## Flows

- Layout: each overlay is laid out on the game's own 180×320 grid, placed over the game with the same whole-number scale the game uses. One unit inside an overlay is one game pixel, so its frames, icons and text scale with the sprites.
- Need bars: a panel at the top of the game with one row per need: its 16×16 icon, its label and a bar filled in whole pixels. A need below 25 is highlighted (orange bar, red label, and a "!" at the bar's end so it doesn't rely on colour alone) and its screen-reader label says it's low.
- Egg: while the pet is an egg, the need bars, coins and care buttons are hidden and a hint at the bottom says to tap it.
- Naming: a hatched pet without a name, which only a new game has, gets a centred panel over the dimmed room, also after a restart. It can't be skipped. The field takes the focus and at most 12 characters, and OK is disabled until the name is valid. The panel is centred above the on-screen keyboard. The evolution announcement, the away note and the reminder offer wait for it.
- Unreadable save: a panel on the game grid says the save can't be opened, is kept untouched, and suggests updating the game. Its text wraps, being a message rather than a label. It has the splash's colour behind it.
- Away note: after 30 minutes or more away, a centred panel over the dimmed room welcomes the player back, says if the pet slept, and names the one thing that matters most: sickness, else the lowest low need, else that it's well. A pet still asleep gets no line about needs, because it can only be given medicine then. The text follows the pet as it is now, so a note left open stays true. The room takes no taps until OK closes the note.
- Evolution announcement: once the room has played the animation, a panel under the pet says it is growing up and names its new stage, Juvenile line or adult form, until OK. For an Elder the title says so instead, and its form follows. The room isn't dimmed, so the pet stays in full view, but takes no taps. The away note and the reminder offer wait for the whole moment. Scruffy forms get the same words as the others.
- Reminder offer: after the first away note is closed, a panel like it asks whether the player wants reminders, with a yes and a no. It waits while an away note is open.
- Save warning: when saving fails, a panel like the away note says the latest changes aren't saved yet, that the game will try again, and that freeing up space can help. It waits for every other panel and for the player to be done with a minigame.
- System bars: the status bar's icons are dark, over the room and the minigames alike. Before Android 15 the navigation bar takes the colour at the bottom of the scene, with light icons during Memory Song, whose colour is dark.
- Reminder text: each need has one gentle line with the pet's name, or "Your pet" while it has none, in the language the app shows. It's built without a widget, because a save can happen off screen.
- Care buttons: the coin balance on a small panel, then the care buttons in rows that wrap. A button whose action can't happen is shown dimmed and reads as disabled to screen readers (see GAME_DESIGN › Care buttons for when). A held button sinks one pixel. Its tap area reaches at least 48 logical pixels each way around the frame, so rows of buttons sit further apart on lower-scale screens.
- Goodbye: once the Elder has retired, a panel under it says it has laid an egg and is off to see the world, until the player wishes it safe travels; then the egg is in the room. Like the evolution announcement, it leaves the pet in full view and takes its taps. The away note, the reminder offer and the save warning don't show over a retired pet.
- Minigames: Play, among the care buttons, opens a menu of the three games; it's disabled during the evolution moment. A locked game is dimmed and says from which stage it opens. A refusal adds one gentle line to the menu. During a run the room's overlays are hidden and a Leave button sits at the top right; Catch adds a left and a right button in the bottom corners, which steer while a finger that landed on them stays down, even if it slides off, and for a quarter of a second on a screen reader's tap; a paused run gets a panel to resume or leave. The results show over the room: the score as a percentage, how much the stat grew (left out if it didn't) and the coins. The away note waits until they're closed.
- Android's back button goes back to the room from the menu, a minigame or its results.
- Debug panel: a "Debug" button at the right edge under the need bars, in the same place while they're hidden, opens a scrolling panel over the dimmed room, with the pet's age and the time left and local date of each stage still to come (for an egg, the time left until it hatches), time jumps, the time speed, a draggable bar per need, coins, rest, health and a new egg. The button of the current speed, rest or health is dimmed; an egg has no needs, rest or health to set. The away note shows over it after a jump. Both flavors have it until the first store release, then development only ([#114](https://github.com/abianche/starling/issues/114)).
- Pet lab: opened from the debug panel, in its place, and closing it goes back there. The preview, the seed and its back and forward arrows stay put while the controls scroll: a field for a seed, a random one, copying the seed, the look, the egg, a young stage, a Juvenile line or an adult form, an adult form as an Elder, and each gene. Genes show as a position (3/8), not a name, because the lists can still change. The egg has no looks, so their buttons are dimmed.

## Rules and edge cases

- Text uses the bundled Pixelify Sans font (OFL; its license ships with the app and is registered at start-up) at 10 game pixels, about one font pixel per game pixel. On a typical phone that's 18–24 logical pixels.
- Colours come from the sprites' palette, with the sprites' outline colour for frames and text. Text on panels and buttons is dark ink on a light fill for contrast.
- Frames, bars and paddings are whole game pixels. Text-sized boxes (buttons, panels) round their size up to whole pixels with an even width, so a centred row still starts on a whole pixel.
- Overlay text is one line and never wraps, except the messages of the away note, the reminder offer, the save warning, the naming panel and the minigame panels. Each label must fit in English and Italian; tests check the longest ones with the real font, which the test setup loads for every test.
- Overlays only cover the game area, not the space around it, except the dimming behind a panel, which covers the whole screen. Where a notch or system bar reaches into the game (e.g. a 16:9 phone, which the game fills), their content is inset by whole game pixels to clear it; usually the space around the game already sits under them and nothing moves.
- Transparent parts of an overlay don't catch taps, so taps reach the pet.

## Why

- The ages and times left in the debug panel are redrawn every second on their own, because the pet provider only reports changes to the pet, not time passing. Time left rounds up to the minute, so it reaches 0 only when it's due.
- The Italian evolution text names the stage on its own line, because "è diventato" would have to agree with the pet's gender.
- Laying out on the game grid (not a fixed logical-pixel size) keeps the overlays' pixels the same size as the sprites' on every screen. See the [decisions log](../../docs/DECISIONS.md).
- Custom framed widgets instead of themed Material buttons: Material shapes, ripples and elevation don't make pixel frames.
- The away note doesn't list every problem: after a long absence that would read as blame, and the need bars already show the rest.

## Related

- [lib/game](../game/CLAUDE.md): owns the pixel grid the overlays share.
- [lib/state](../state/CLAUDE.md): the pet provider the overlays read and act on, and the pet lab.
- [lib/art](../art/CLAUDE.md): draws the pet lab's preview.
