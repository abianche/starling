# Domain

The pure Dart rules of the pet, with no Flutter or Flame. It holds the pet's state (its genome, its name, the four needs, the four growth stats, its life stage, line and adult form, the latest stage the player has seen it grow into, the egg's warmth and when it hatched, whether it is awake, napping or asleep for the night, whether it is sick, its coins, and the day's minigame plays), the `Simulator` that moves it through time, the offline catch-up (`CatchUp`), what the away note talks about (`AwayTopic`), when a need will next want the player (`LookAhead`), the sleep rules (`SleepSchedule`, `Sleep`), the care actions (`Care`), the Bond rules (`Bond`), care quality (`CareQuality`), the egg and life stages (`Growth`), the line and adult form (`Evolution`), retiring and the next generation's egg (`Generations`), the name (`PetName`), sickness (`Sickness`), the coins wallet (`Wallet`), the minigame rules (`Minigames`), the debug panel's edits (`DebugEdit`), and the genome a seed gives (`Genome`, `SeededRandom`).

## Flows

- New game: `PetState.newEgg` lays an unnamed egg with the genome of a seed it's given, full needs, zero growth stats and 30 coins, awake and well, not yet hatched.
- Egg: it hatches 10 minutes after it's laid. Each tap (`Growth.warm`) takes 5 seconds off, up to 60 taps, and hatches it at once if that reaches its time. The simulator leaves an egg as it is until it's due, then turns it into a Hatchling hatched at that moment and simulates on from there.
- Name: once hatched, a new game's pet waits for a name. A later generation's egg already has its parent's, so nothing is asked. `PetName` trims it and accepts 1 to 12 characters, counted as the player sees them.
- Time: `Simulator.advance(state, from, to, schedule:)` takes one step per wall-clock minute boundary between the two times. Each step first applies the minute that just passed at the pet's current rest, then sets its rest for the new minute.
- Decay: an awake minute adds 4 units to every need's decay progress, an asleep minute 1, and a need drops by 1 when its progress reaches 4 × its interval (Fullness 12, Energy 15, Mood 10, Hygiene 20 minutes). Mood counts double while Fullness, Energy or Hygiene is below 25. While asleep, Energy doesn't drop: it rises by 1 every 3 minutes.
- Hatchling: every drop in needs is twice as fast, on top of the sleep and low-need rates. Energy gained asleep is the same as in other stages.
- Stages: at the end of each simulator step, the pet becomes a Fledgling, Juvenile, Adult and Elder once 1, 4, 11 and 25 days have passed since `hatchedAt`. Each change resets care quality; finishing the Juvenile stage keeps its percent in `juvenileCareQuality`. The same ages tell the debug panel which stages are still to come and when each is due.
- Evolution: a pet becoming a Juvenile takes the line of its highest growth stat: Swift (Agility), Clever (Smarts), Sturdy (Strength) or Gentle (Bond). Becoming an Adult, it gets its line's well-cared-for form at 60% Juvenile care quality or more, else the scruffy one. A well-cared-for pet with Bond 90 or more and no growth stat below 40 becomes an Aurora instead.
- Retiring: 28 days after `hatchedAt` an Elder retires (`Generations.retireIfDue`), awake, well and with full needs. From then on the simulator returns it unchanged, until `Generations.nextEgg` gives the egg that replaces it, with its genome, seed, name, coins (at least 30) and 10 points in its highest growth stat, ties as for the line.
- Seen stage: a pet that grows past the latest stage the player saw is unseen until that stage is marked as seen. It starts at Hatchling, because hatching has no moment of its own: naming the pet marks it in a new game, and nothing does in later generations.
- Night: the pet is asleep for the night whenever the new minute is inside the `SleepSchedule` (default 22:00–07:00, read in the time zone of `to`), and wakes on the first minute outside it. An Elder's night starts an hour earlier and ends an hour later (`SleepSchedule.forStage`).
- Nap: `Sleep.startNap(pet, now)` puts an awake pet below 100 Energy to nap. It ends on the step that reaches Energy 100 or 60 minutes, or with `Sleep.wake`. A nap running into the night becomes night sleep.
- Care: `Care.apply(pet, action, now)` gives a meal (+40 Fullness, −5 Hygiene), snack (+15 Fullness, +3 Mood), bath (Hygiene to 100), cuddle (+5 Mood) or medicine, and returns `CareDone` with the new pet or `CareRejected` with the reason.
- Bond: a cuddle gives +1 Bond while cuddles have given less than 5 on `now`'s day (`countingDay`). Each simulator step marks a need that drops below 30 as low since that minute (`BondProgress.lowSince`), and a meal pushing Hygiene below 30 marks it at the meal. A care action raising a marked need, or a nap for marked Energy, within 30 minutes of the mark gives +2 Bond per need; raising it spends the mark either way.
- Care quality: each simulator step counts its minute in `CareQualityProgress.minutes`, and in `wellMinutes` too if all four needs were above 25 when the minute started, awake or asleep. `CareQuality.percent` is the share from 0 to 100; `CareQuality.reset` empties the count for a new stage and returns the finished stage's percent.
- Coins: `Wallet.earn(pet, amount)` adds coins; `Wallet.spend(pet, amount)` takes them away, or returns null and changes nothing when the pet has fewer than `amount`. Medicine spends; minigames earn.
- Minigames: `Minigames.refusal(pet)` says why the pet won't start one, or null: locked before Fledgling, retired, sick, Energy below 20, Mood below 20, in that order. `Minigames.finish(pet, game, score, now)` turns a score from 0 to 1 into up to +6 of the game's stat (Catch Agility, Memory Song Smarts, Tug of War Strength) and 5 to 20 coins, takes 10 Energy and 5 Hygiene and gives +10 Mood. Plays 1–3 of a game on `now`'s day (`countingDay`) give full growth, 4–6 half, later ones none. It returns the pet with the growth and coins it got.
- Sickness: each simulator step counts, for a well pet, the unbroken minutes each need has been at 0 and Hygiene below 15 when the minute started (`SicknessProgress`). A need at 0 for 3 hours, or Hygiene below 15 for 6, makes it sick. Medicine (`Care.apply` with `CareAction.medicine`) costs 15 coins, or nothing with fewer than 15; after it, each minute that starts asleep (nap or night) counts, and 60 in total cure the pet and empty the counts.
- Catch-up: `CatchUp.run(state, lastSeen, now, schedule:)` simulates the gap up to `now`, at most its last 48 hours, and returns an `AwaySummary`: real and simulated time away, the pet before and after, and whether it slept (napped or night) or got sick. An absence of 30 minutes or more deserves the away note.
- Away note: `AwayTopic.of(pet)` picks the one thing that matters most: sickness (medicine, or rest once given), else the lowest need below 25, else that the pet is well. A sleeping pet that isn't sick has no topic, because its needs can't be cared for until it wakes. The text is built in `lib/ui/`.
- Look-ahead: `LookAhead.nextNeed(pet, now, schedule:)` simulates up to 48 hours ahead to the first minute a need drops below 20, and returns the need and when to remind the player: that minute, or its wake-up time if the pet is asleep for the night then.
- Genome: `Genome.fromSeed(seed)` picks one variant of each gene (body, eyes, wings, tail, markings, palette), all equally likely, for a seed from 0 to 4,294,967,295; any other seed throws.
- Debug: `DebugEdit` sets a need, the rest or the health directly, keeping the low-need marks and sickness counts in step and giving no Bond; it leaves an egg unchanged. `SleepSchedule.nextBedtime` and `nextWakeUp` give the times the debug panel jumps to.
- Change: rules never edit a pet; they build a new state from the old one with the changed values.

## Rules and edge cases

- Every need and growth stat is a whole number from 0 to 100. Values outside the range are clamped whenever a state is built, so a rule can add or subtract without checking bounds.
- Time running backwards (`to` before `from`, or `now` before `lastSeen`) changes nothing.
- An egg has no need decay, sleep, sickness or care quality, and refuses every care action and naps.
- An egg that was due long ago hatched when it was due, even past the catch-up cap, so its age is right.
- The player can't wake the pet at night, and can't start a nap while asleep or at full Energy: those actions return the pet unchanged.
- A napping or sleeping pet refuses every care action but medicine (`CareRejection.asleep`); the player can wake a nap first. Medicine is refused for a well pet (`notSick`) and once given for this sickness (`medicineGiven`).
- While sick, no growth stat changes: Bond rewards and cuddles give nothing, and cuddles don't count towards the daily cap. Sleep before medicine doesn't count towards the cure, and a sick pet never gets worse.
- A need answered once stays unmarked until it climbs back to 30 and drops again, so one drop pays once. A need back at 30 or above, even through sleep, loses its mark without paying. Time passing never gives Bond.
- The daily limits (cuddle Bond, minigame plays) count on the later of `now`'s local day and the day they last counted (`countingDay`), so a local day that goes back, as when travelling west, doesn't start them over.
- Coins are a whole number of 0 or more with no upper limit; a negative balance is clamped to 0 when a state is built. A negative earn or spend amount is a bug and throws.
- A napping or sleeping pet plays minigames for now, and stays asleep. A refusal only stops a play from starting: a pet that got sick or tired during it, or retired, still gets the coins and Mood. While sick it doesn't grow and the play doesn't count towards the day's.
- Play raises Mood, so it can answer a low Mood for Bond like care does. A score outside 0 to 1, or a play finished before Fledgling, is a bug and throws.
- Care quality rounds down, so 59.9% stays below a 60% threshold. A stage with no minutes yet is at 100%. A need at exactly 25 is not above it.
- The look-ahead skips a need already below 20, and Energy dropping below it at bedtime, because sleep fills it up before the pet wakes up. It finds nothing when no other need gets there, since Energy fills up again at night. Two needs dropping in the same minute give the first in the usual order.
- Age is real time: sickness and time past the catch-up cap count too. After a long absence the first simulated minute brings the pet to its due stage, passing through any in between; a stage with no minutes lived finishes at 100% care quality. A clock moved back never undoes a stage.
- However long the absence, a pet retires once and waits: no egg is laid, and none hatches, without the player. A retired pet has no reminder, because none of its needs will drop. Nor does a need that drops in its last night, if it retires before the wake-up time the reminder would wait for.
- Line ties go to Bond, then Smarts, Agility and Strength, so a pet with no growth at all is Gentle. Aurora ignores the line. Line and form are picked once and kept: later growth doesn't change them, and an Aurora keeps its line. An Elder keeps both.
- Life stages run Egg, Hatchling, Fledgling, Juvenile, Adult, Elder. The hatch time is empty while the pet is an egg, and the name until the player gives one in a new game; later generations have it from the egg. Once set, neither is ever changed or cleared. The egg's warmth goes when it hatches.
- A seed always gives the same genome as long as the variants of each gene stay the same, because it picks them by position. They can change freely until the first public release; after it, adding, removing or reordering any gives existing seeds other pets. Each gene has its own random stream, so changing how one is picked leaves the others alone.
- Genes are cosmetic: no need, stat, care or evolution rule reads them. A pet keeps its genome and seed for life; a crossed pet has no seed.

## Why

- The state is immutable so the simulator can step it forward and tests can compare snapshots by value.
- Leftover minutes live in the state (`DecayProgress`), not in the clock: later rules change rates (sleep, hatchlings, low needs), and a drop schedule tied to clock minutes can't express rates like every 2.5 minutes.
- Decay progress is in quarter minutes so sleep's quarter rate stays exact across transitions; Energy's rise has its own counter (`energyGain`).
- Night versus nap is part of the state (`Rest`) because only a nap ends at full Energy or by the player, and only the night ends at the wake-up time.
- Catch-up simulates the 48 hours ending at `now`, not the 48 after `lastSeen`, so the pet's rest matches the current time.
- Care returns a result instead of the unchanged pet so the UI can tell the player why nothing happened.
- Low needs are marked with the time they dropped, not checked against the clock, because only the simulator sees the minute a need crosses 30; a care action happens later at its own `now`.
- Energy can only be answered by a nap, so starting a nap counts as raising it.
- Care quality reads the needs at the start of each minute, so a care action between steps counts for the whole next minute and a drop counts from the minute after it.
- The minute that reaches a stage boundary counts for the old stage, because it was lived in it.
- Sickness counts minutes in the state rather than marking a start time, like care quality, so a catch-up makes the pet sick at the exact minute and split advances agree with one long one.
- The cure adds up sleep across naps because a nap ends at full Energy: a sick pet with high Energy couldn't sleep 60 minutes in one go before night.
- The days of the cuddle Bond and the minigame plays are kept as calendar dates at midnight UTC, so they compare equal after a save and load and in any time zone.
- Steps count minute boundaries rather than whole elapsed minutes, so a caller advancing every few seconds still sees the pet decay.
- `SeededRandom` (SplitMix64) replaces `dart:math`'s `Random`, whose sequence for a seed can change between Dart releases.

## Related

- [Game design](../../docs/GAME_DESIGN.md) › Real time, Stats and needs, Starting values, Life cycle and evolution, Neglect, sickness and fairness.
