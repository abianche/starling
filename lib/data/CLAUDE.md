# Data

The only code that touches storage. `SaveRepository` keeps the player's one pet on the device as a versioned JSON file, loads it at start and replaces it after every save, and refuses to overwrite a save it couldn't read.

## Flows

- Start: `main` opens the repository in the app support directory and loads the save before the app runs. It finds no save (a new game), a save (the pet, `lastSeen`, the time it was last simulated to, and the player's answer about reminders), or an unreadable save.
- Load: read `save.json`, run the migration steps from its format version up to the current one, then build the pet from it.
- Save: encode the pet, `lastSeen` and the reminders answer with the current format version, write them to a temporary file, flush it and rename it over `save.json`. Saves run one at a time, in the order they were asked for, so two quick actions can't interleave their writes.

## Rules and edge cases

- The format version is 10. Version 1 had no answer about reminders; its saves load as not asked yet. Version 2 had no Juvenile care quality; its saves load with none, as no pet could be an Adult yet. Version 3 didn't keep when an egg was laid; its eggs count as laid when they were last seen. Version 4 had no genome; its pets get a seed from the time they hatched, or were laid while still an egg, so the same save always gives the same look. Version 5 had no line or adult form; its Juveniles and Adults get the ones their saved growth stats and Juvenile care quality earn. Version 6 didn't keep which stage the player had seen; its pets count as seen as they are. Version 7 had no minigame plays; its saves load with none. Version 8 had no Elder; an Adult old enough is loaded as an Adult and becomes one in the game, so the player sees it happen. Version 9 didn't keep whether an Elder has retired; none could, so its pets haven't. Each format change bumps it by one and adds a migration step to the ordered list; a released version is never edited. The tests load one fixture per version, each checked to come back with its name, stage and stats.
- The genome is stored whole, gene by gene, next to the seed it came from, which is empty for a crossed pet. A saved genome is never worked out again from its seed, so a later change to the generator can't change a living pet. Removing or renaming a variant does need a migration, or a pet that has it can't be loaded.
- A save is unreadable when its file can't be read, its JSON is damaged, a field is missing or has the wrong type or an unknown value, or its format version is missing or newer than this build. The file is kept as it is, and every later save attempt fails, so nothing overwrites it.
- Times are stored as UTC instants and read back in local time, so a change of time zone doesn't change how long the pet was away. The days of the daily limits are calendar dates that stay at midnight UTC, as the domain keeps them: the cuddle day is stored as that instant, the day of the minigame plays as `yyyy-mm-dd`.
- A crash during a save leaves either the old file or the new one; a leftover temporary file is replaced by the next save.

## Why

- The temporary file and rename make the write atomic, because the save is the only copy of the pet. See the [decisions log](../../docs/DECISIONS.md).
- An unreadable save stops the game rather than starting a new pet: the likely cause is an older build opening a newer save, and a new pet saved over it would lose the real one.

## Related

- [lib/state](../state/CLAUDE.md): the pet provider loads from and saves through the repository.
- [lib/domain](../domain/CLAUDE.md): the pet state that is saved.
