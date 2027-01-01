# Starling game design

The source of truth for gameplay. Update it in the same PR as any change to a design decision. Rates and thresholds are starting points to tune in playtests.

## Overview

Starling is an offline virtual pet for phones and tablets, built with Flutter and Flame. You hatch an egg and raise the creature for about four weeks of real time. How you care for it, and the minigames you play with it, decide which of the nine adult forms it becomes. When it grows old it leaves an egg that inherits something from it, so the game goes on from generation to generation.

Design pillars:

- **Lives in real time.** The creature eats, sleeps and grows even when the app is closed.
- **Play decides who it becomes.** Minigames aren't side content: they are how you guide its evolution.
- **Kind, never cruel.** Neglect has consequences, but a busy week never ends the game.
- **Offline first.** The core game needs no account, server or connection, and saves on the device. Optional online extras may come later, but playing will never need them.

## Game loop

The player visits the creature about three times a day, for 2–5 minutes each time. A visit goes like this:

1. **Catch up.** On opening, the game simulates the time since the last visit and shows a short "while you were away" note.
2. **Look at the creature.** Mood, animations and need bars show what it wants. It breathes, and while idle it blinks and makes small gestures at irregular times: it looks around, shuffles its wings, wags its tail or ruffles its head feathers. Each line has its own temperament, which adults keep: Swift is lively and mostly moves its wings, Clever mostly looks around, Sturdy moves rarely and mostly wags its tail, Gentle is calm and never shuffles its wings. The young do a bit of everything. It hops with open wings every few seconds when happy, sways slowly when sad or sick, and sleeps with rising "z"s. An Elder does it all more slowly. A cuddle gets a heart and, unless it's sick, a happy face.
3. **Care.** Feed it, wash it, let it nap, give it medicine if it's sick.
4. **Play.** One or two minigames. They raise Mood, grow a stat and earn coins for food and toys.
5. **Leave.** The game saves and schedules a local notification for the next real need (for example when Fullness is running low).

**Real time.** The creature follows the device clock. It falls asleep and wakes up on its own by the schedule (22:00–07:00 local time, 21:00–08:00 for an Elder), and while it sleeps its needs drop much more slowly. While it's awake, the player can start a nap.

**Offline catch-up.** Save a `lastSeen` timestamp. On resume, simulate the gap in fixed 1-minute steps, capped at 48 hours, so a long absence can't wipe out progress. If the clock went backwards, ignore the gap instead of punishing or rewarding.

## Stats and needs

The creature has two kinds of values: **needs**, which drop over time and should be kept high, and **growth stats**, which only go up and decide what it evolves into. All values range from 0 to 100.

| Stat | Kind | Drops (awake) | Raised by |
|------|------|---------------|-----------|
| Fullness | Need | −1 every 12 min | Food (meal +40, snack +15) |
| Energy | Need | −1 every 15 min, faster during minigames | Sleep, naps |
| Mood | Need | −1 every 10 min, faster when other needs are low | Minigames, toys, cuddles |
| Hygiene | Need | −1 every 20 min, after meals and play | Bath |
| Agility | Growth | Never | Catch minigame |
| Smarts | Growth | Never | Memory Song minigame |
| Strength | Growth | Never | Tug of War minigame |
| Bond | Growth | Never | Hide and Seek, cuddles, answering needs quickly |

**Care quality** is a hidden score of how well the needs were kept during the current stage (the share of time all four stayed above 25). It decides whether the adult grows up well cared for or scruffy.

## Life cycle and evolution

A creature lives about four weeks of real time. It branches twice: on day 4 its highest growth stat picks one of four lines, and on day 11 the care quality it got as a Juvenile picks the outcome.

| Stage | Duration | What happens |
|-------|----------|--------------|
| Egg (Uovo) | About 10 min | Tap it to keep it warm until it hatches |
| Hatchling (Cucciolo) | Day 0–1 | Needs drop fast; lots of small care |
| Fledgling (Piccolo) | Day 1–4 | Minigames unlock and growth stats start to count |
| Juvenile (Giovane) | Day 4–11 | The line is decided by the highest growth stat |
| Adult (Adulto) | Day 11–25 | The final form is decided by care quality; all minigames available |
| Elder (Anziano) | Day 25–28 | Slower, sleeps more, then lays an egg and retires |

Days are counted in real time from the moment the egg hatches. Only holiday mode pauses them: sickness doesn't, and neither does an absence longer than the 48-hour catch-up. A stage the player missed entirely counts as 100% care quality.

Evolution tree: play picks the line, care picks the outcome.

| Juvenile line (day 4) | Picked by | Well cared for (day 11) | Scruffy (day 11) |
|-----------------------|-----------|-------------------------|------------------|
| Swift | Highest Agility | Darter | Scrapwing |
| Clever | Highest Smarts | Sage | Muddle |
| Sturdy | Highest Strength | Bulwark | Brute |
| Gentle | Highest Bond | Lumen | Mope |

**Aurora** is the rare form, reachable from any line: Bond 90+, no growth stat below 40 on day 11, and well cared for as a Juvenile.

A well-cared-for adult needs 60% care quality or more as a Juvenile; below that it grows up scruffy, still lovable but with a messier look.

**The moment.** When the creature grows into a new stage it flickers into its new form with a golden halo, then a panel names the stage, line or form. If it grew while the player was away, the moment plays on their return, before the away note; several stages missed give one moment, straight to the current form. Hatching has no such moment: in a new game, naming the creature marks it; later generations already have their name. The words are the same for every form, scruffy ones included; becoming an Elder has a title of its own, as it has already grown up.

**Old age.** An Elder keeps its genome, line and adult form, with silvered plumage and a white beard. Nothing about it is sad: its needs, care and minigames work as for an Adult, it only moves more slowly and has a longer night.

**Retiring.** On day 28 the Elder lays its egg and sets off to see the world. It leaves happy, whatever its care: awake, well and with full needs. A panel under it says so, and never anything that could be read as a death. The goodbye waits for the player, however long they're away, and time stands still for the Elder meanwhile. It starts no new minigame either, but one it retires in still counts. It comes after the evolution moment and takes the place of the away note. The egg is laid when the player says goodbye, so nobody misses the hatching.

**Generations.** The Elder's egg starts with +10 in the parent's highest growth stat (ties as on day 4), and inherits its genome, its name and the player's coins. The name isn't asked again. Care quality, line and form start over. Later, a Hall of Fame keeps every adult you raised, so filling all nine slots is the long-term goal.

## Procedural pets

Every pet is one of a kind. Its look comes from a **genome**: one gene each for body, eyes, wings, tail, markings and palette.

- **From a seed.** A new egg gets a random seed, a whole number from 0 to 4,294,967,295, and the seed gives the genome. The same seed always gives the same pet.
- **Variants.** 6 bodies, 8 eyes, 6 wings, 6 tails, 8 markings and 24 palettes, all equally likely: 331,776 looks. The lists can change freely until the first public release; after it, a change gives existing seeds other pets.
- **For life.** The genome never changes, from egg to Elder. The egg already shows its palette.
- **Only looks.** Genes never change needs, growth stats, care or evolution, so no pet is born better than another.
- **Genome and evolution.** The genome makes the individual; play and care still pick its stage and form. Each adult form keeps its own proportions, head feathers and scruffiness, so all nine can be told apart on any genome. The young are smaller, with bigger faces and shorter wings, and each Juvenile line hints at its adults: Swift is slim with swept-back head feathers, Clever has short pale brows, Sturdy is broad with one feather and Gentle has a curled one. Forms with the same proportions also have a mark of their own: Sage long pale brows, Lumen a golden star, Aurora golden feather tips, Muddle tousled head feathers and Mope drooping ones.

**Crossing.** Two genomes make a new one. Each gene comes whole from one parent or the other, with equal chance, and has a 5% chance of a mutation: a new random variant instead. Name, stats and coins aren't crossed. In the game, a friend's pet becomes the second parent of the next egg; the player still raises one creature at a time. The details are an [open question](#open-questions), and until sharing exists crossing is only in the pet lab.

## Minigames

Each minigame lasts 30–90 seconds, uses some Energy, raises Mood and grows one stat. That makes "what do I play today?" the main way to guide evolution.

| Minigame | How it plays | Grows | Length | Unlocks |
|----------|--------------|-------|--------|---------|
| Catch | Tilt the device, or hold the on-screen buttons, to catch falling fruit and dodge rocks | Agility | 45 s | Fledgling |
| Memory Song | The creature sings a sequence of notes on four keys; repeat it, one note longer each round | Smarts | Until the first mistake, ~60 s | Fledgling |
| Tug of War | Tap in time with the beat to beat a little rival creature | Strength | 30 s | Fledgling |
| Hide and Seek | The creature hides in its room; tap the furniture to find it, with fewer hints each time | Bond | ~60 s | Fledgling |
| Bubble Bath | Swipe to pop soap bubbles before they float away | Hygiene (care) | 30 s | Hatchling |

**Rewards.** A good score gives up to +6 to the minigame's stat and 5–20 coins for food, toys and room items.

**Diminishing returns.** The first three plays of a minigame each day give full growth, the next three half, and the rest only coins and Mood. Repeating one game in a single session doesn't pay, and coming back several times a day does.

**Refusals.** A creature low on Energy or Mood refuses to play, so players learn to care for it before playing (thresholds in [Starting values](#starting-values)).

**Playing.** The Play button opens a menu of the minigames. Locked ones say from which stage they open. A refusal is a gentle line in the menu. The player can leave a game midway: it costs and gives nothing, and doesn't count as a play. A game left in the background stays paused until the player resumes it. At the end, back in the room, the results show the score as a percentage, the stat's growth if there was any, and the coins. The evolution moment and the away note wait while the menu, a game or its results are open.

**Catch.** Leaning the device sideways moves a basket at the bottom of the screen; the angle it's held at when the game starts, or goes on after a pause, is the middle. Two buttons on the ground, one in each corner, move the basket too while held. Both ways work in the same game with nothing to set: after a button the basket stays where it is until the player clearly leans the device. Fruit and rocks fall faster and more often as the 45 seconds go by. The score is the fruit caught minus the rocks hit, out of all the fruit that fell, and never below 0. A bar shows the time left, a sparkle marks a catch and the basket shakes when a rock hits it.

**Memory Song.** Four big keys, each with its own colour, shape and place. The creature hops as each key lights up, then dots appear, one per note, and fill as the player repeats the song. A round done right makes it cheer and adds one note at the end of the same song. After a mistake the right key lights up for a moment, then the game ends. The score is the rounds done right out of 8, and the song goes on past 8 until a mistake or the end of the 60 seconds, which can cut a round short. After a pause the creature sings the round again.

**Tug of War.** The creature and a little rival, a random Fledgling of another colour, pull a rope with a flag in the middle. A ring closes in on a pad and reaches it on the beat, and the pad lights up while a tap is in time. A tap anywhere on the screen counts. In time, it pulls the rope toward the creature; a mistimed tap, or a beat without one, lets the rival pull. The beats get faster as the 30 seconds go by. The score is where the rope ends up, from 0 at the rival's end to 1 at the creature's, so it takes a hit on every beat to get full marks. After a pause the game stands still for a second, so the player can find the beat again.

## Neglect, sickness and fairness

The creature never dies from neglect. Neglect costs care quality and the well-cared-for adult form, never the save. This is a fixed rule, with no permadeath option.

- **Sickness.** If a need stays at 0 for 3 hours, or Hygiene stays below 15 for 6 hours, the creature gets sick. Its growth stats stop until you give it medicine (costs coins, free if you can't afford it) and let it rest.
- **Sulking.** After a long absence (over 24 hours) the creature sulks for a while: lower Mood and a few refusals before it's affectionate again. The absence is felt, without harsh punishment.
- **Holiday mode.** In settings you can send the creature to grandma's for up to 7 days. Needs and growth pause and nothing is lost.
- **Nights are safe.** Needs drop slowly during sleep, so nobody has to wake up for it.
- **Clock changes.** Moving the clock backwards is ignored. Moving it forwards counts as a normal absence, with the same 48-hour cap. If the local date goes back, as when travelling west across midnight, the daily limits (Bond from cuddles, minigame plays) don't start over: they reset once the local date passes the last one they counted.

## Starting values

Exact numbers for the rules above, so the domain can test them. They are tuned in the real-world test (milestone 7).

- **Sleep:** while asleep, needs drop at a quarter of the awake rate and Energy rises by 1 every 3 minutes.
- **Elder:** falls asleep an hour earlier and wakes up an hour later, 21:00–08:00, and its animations take half as long again.
- **Naps:** last until Energy is 100, 60 minutes pass or the player wakes the creature.
- **Mood:** drops twice as fast while any other need is below 25.
- **Hatchling:** needs drop twice as fast, on top of the other rates: asleep too, and Mood four times as fast while another need is below 25.
- **Care actions:** meal +40 Fullness and −5 Hygiene; snack +15 Fullness and +3 Mood; bath sets Hygiene to 100; cuddle +5 Mood. While the creature naps or sleeps at night, only medicine is available.
- **Bond:** cuddle +1, at most +5 a day from cuddles (local midnight resets the count). Raising a need within 30 minutes of it dropping below 30 gives +2 for each need raised, once per drop; starting a nap counts as raising Energy.
- **Sickness:** each need counts its own unbroken time at 0. While sick, no growth stat changes, Bond included.
- **Sickness cure:** medicine, once per sickness, then 60 minutes of sleep (nap or night) in total, across several naps if needed.
- **Coins:** a new game's egg starts with 30 coins. Coins carry over to the next generation, topped up to 30 if there are fewer. Medicine costs 15. A player who can't afford it gets it free.
- **Minigames:** each play costs 10 Energy and 5 Hygiene and gives +10 Mood. The creature refuses below 20 Energy, below 20 Mood or while sick, checked only at the start; for now it also plays while napping or asleep at night, and stays asleep. A finished play always gives its coins and Mood, but a creature that got sick during it doesn't grow, and that play doesn't count towards the day's. A play counts on the day it ends; the daily play counter resets at local midnight. Growth and coins round to the nearest whole number.
- **Catch:** one drop in four is a rock. Drops land from every 1.3 to every 0.65 seconds and fall from 75 to 180 game pixels a second, start to end. A lean of 20° takes the basket all the way to a side. The buttons move it 160 game pixels a second, and a lean of 10° gives it back to the tilt. Every run can be played perfectly either way.
- **Memory Song:** the first round has one note. Notes follow each other every 0.6 seconds in the first round, 0.03 less each round, down to 0.4. A player who takes 0.8 seconds a key reaches the full score in time.
- **Tug of War:** 35 beats, the first at 2 seconds, then from every 1 to every 0.6 seconds, start to end. A tap up to 0.15 seconds before or after a beat is in time. Every pull moves the rope by the same step, and tapping wildly scores next to nothing.
- **Egg:** hatches 10 minutes after it's laid; each tap takes 5 seconds off, at most 5 minutes in total. It has no needs, sleep or care, so the room shows only the egg and a hint to warm it. It hatches on time even while the player is away, day or night, and its needs start dropping then.
- **Name:** asked only in a new game, as later generations keep their parent's. It's asked as soon as the player sees the hatched creature, before the away note, and can't be skipped: 1–12 characters as the player sees them, without the spaces around them.
- **Line ties on day 4:** Bond wins, then Smarts, then Agility, then Strength.
- **Away note:** shown after an absence of 30 minutes or more, over the room until the player presses OK. It says whether the creature slept, then only the one thing that matters most: sickness (and that medicine helps), else its lowest need below 25, else that it's doing well. A creature still asleep gets no line about needs. Never a list of problems, never blame.
- **Reminders:** one notification, when the next need drops below 20; at night it waits for 07:00, or 08:00 for an Elder. A need already below 20 gets none, nor does Energy dropping below 20 at bedtime, because sleep fills it up, nor an Elder that will have retired by then. The game offers them once, when the player closes the first away note, and doesn't ask again after a no.
- **Looks:** the creature looks sick while sick, else asleep while it naps or sleeps at night, else happy at Mood 75 or more and sad below 25.
- **Room:** the pet stands on the floor of its room, between a window and food bowl on its left and a bed on its right, clear of the need bars and buttons. The window shows night while the pet sleeps for the night, and day otherwise: during naps and for an egg too.
- **Need bars:** each need shows as a bar with an icon and a label; a bar below 25 is highlighted.
- **Care buttons:** meal, snack, bath and nap (wake while napping) sit under the coin balance; play is always there; medicine shows only while sick, with its price or "free". A button is disabled when its action can't happen: care while napping or asleep at night, a nap at night or at full Energy, medicine once given, play during the evolution moment.

## Architecture overview

Creature rules are pure Dart, with no Flutter imports, so they can be unit tested and fast-forwarded. Flame only draws the creature and runs the minigames. Details are in [ARCHITECTURE.md](ARCHITECTURE.md).

**Debug time speed.** The debug panel can run time at ×1, ×60 or ×1440, so a whole four-week life can be tested in minutes. From the first store release, production builds always run at ×1.

**Debug panel.** A "Debug" button under the need bars opens a panel for testing. It shows the pet's age and when it reaches each next stage (or hatches), jumps ahead in time (the pet lives through the jump as time away), sets the time speed, sets the needs, coins, rest and health, and lays a new egg. Development builds always have it; production builds have it only until the first store release ([#114](https://github.com/abianche/starling/issues/114)), so players never do.

**Pet lab.** Opened from the debug panel, so only in the builds that have it. Type a seed or roll a random one to see its pet in any look and form, change single genes, browse many pets in a gallery, cross two of them and put the result in the room.

## MVP scope and milestones

The first playable version has one creature with a full life from egg to adult, three minigames (Catch, Memory Song and Tug of War) and the full evolution tree: all four lines and all nine adult forms. Bond grows from cuddles and answering needs quickly, so the Gentle line needs no minigame.

MVP-only rules:

- **No shop.** Food is free; coins only buy medicine.
- **Memory Song and Tug of War are visual only:** the keys flash instead of singing and the beat is a pulse, until audio lands.
- **Sleep hours are fixed** at 22:00–07:00, an hour longer at each end for an Elder, with no settings screen.

Milestones, one per GitHub milestone:

1. **Simulation core.** Domain model, `Simulator.advance`, sleep and naps, offline catch-up, care, Bond, care quality, coins and sickness, with unit tests. No graphics yet.
2. **Main room.** A Flame scene with a placeholder creature sprite, need bars, care buttons (food, bath, nap, medicine) and the pixel-art UI theme.
3. **Persistence.** Save and load, catch-up on resume, the "while you were away" note, local notifications.
4. **Life stages.** Egg to adult, the full evolution rules and the debug time speed selector.
5. **Minigames.** Catch, Memory Song and Tug of War, with growth rewards and diminishing returns.
6. **Look and feel.** The room, creature animations, minigame art, app icon and splash.
7. **Real-world test.** Raise a creature at ×1 speed on a real phone for a week and tune the drop rates by feel.

After the MVP, done: procedural pets and the pet lab (GitHub milestone M8).

Then the **public release** (GitHub milestone M10): the Elder and the next generation, the App Store, Play open testing and the portfolio pages. Development pauses after it.

Parked while development is paused, so described in this doc but not in the game: pet sharing and visits, crossing pets and custom sleep hours (GitHub milestone Someday), the Hall of Fame, sulking, holiday mode, a settings screen, Bubble Bath, Hide and Seek, room decoration, audio.

## Design decisions

| Topic | Decision |
|-------|----------|
| Art style | Pixel art (chosen after comparing with a vector style) |
| Sprite resolution | Creature 64×64 pixels (soft shading, feathers, eyes with irises), items and icons 16×16, backgrounds at 4 pixels per dot |
| UI style | Overlays look like part of the game: pixel frames, the sprites' palette and a bundled pixel font (Pixelify Sans, OFL), laid out on the game's 180×320 grid at the same scale as the sprites |
| Screen | Portrait, a fixed 180×320 game-pixel canvas shown at whole-number scale. The backgrounds of the room and the minigames go on to the edges of the screen. Android devices and iPhones locked to portrait |
| Art production | Pixel art generated from parameters, not hand drawings. The app draws the creature and its egg from the genome, stage, form and expression while it runs; items, icons, the room, the minigames' art, the app icon and the store art are exported as PNGs by a script (`tool/sprites/`, Dart) and committed |
| App icon | A plum Fledgling's head on plain gold, drawn by the same code as the pets; development builds add a "DEV" band |
| Pet look | Procedural: a genome from a seed, cosmetic only and fixed for life |
| Number of creatures | One at a time |
| Name | The player names the creature, and the name passes to the next generations |
| Lifespan | No permadeath: the creature never dies |
| Business model | Free for now; no third-party ads or analytics SDKs |
| Notifications | Gentle, never guilt-tripping |

## Open questions

- [ ] How exactly does a friend's pet become the second parent of the next egg? The direction is chosen; the details are settled in [#99](https://github.com/abianche/starling/issues/99).
- [ ] Is four weeks the right lifespan, or should the first creature grow faster to hook new players? Postponed: not a priority for now.
