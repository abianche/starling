import '../domain/evolution.dart';
import '../domain/genome.dart';

/// The save format version this build writes.
const int saveFormatVersion = 10;

/// A step that turns a save of one format version into the next.
typedef Migration = Map<String, Object?> Function(Map<String, Object?> json);

/// The migration steps, in order: `migrations[i]` turns version `i + 1` into
/// `i + 2`. A released version is never edited; a format change bumps
/// [saveFormatVersion] and adds its step here.
const List<Migration> migrations = [
  _addReminders,
  _addJuvenileCareQuality,
  _addEgg,
  _addGenome,
  _addEvolution,
  _addSeenStage,
  _addMinigamePlays,
  _addElder,
  _addRetired,
];

/// Version 2 remembers the player's answer about reminders.
Map<String, Object?> _addReminders(Map<String, Object?> json) => {
  ...json,
  'formatVersion': 2,
  'reminders': 'notAsked',
};

/// Version 3 keeps the care quality of the finished Juvenile stage. No pet
/// could reach Adult before it, so there is none yet.
Map<String, Object?> _addJuvenileCareQuality(Map<String, Object?> json) => {
  ...json,
  'formatVersion': 3,
  'pet': {...json['pet']! as Map, 'juvenileCareQuality': null},
};

/// Version 4 keeps when an egg was laid and the taps that warmed it. Eggs from
/// before it count as laid when they were last seen.
Map<String, Object?> _addEgg(Map<String, Object?> json) {
  final pet = json['pet']! as Map;
  return {
    ...json,
    'formatVersion': 4,
    'pet': {
      ...pet,
      'egg': pet['stage'] == 'egg'
          ? {'laidAt': json['lastSeen'], 'warmTaps': 0}
          : null,
    },
  };
}

/// Version 5 keeps the pet's genome and the seed it came from. A pet from
/// before it gets the seed in the time it hatched, or was laid while still an
/// egg, so the same save always gives the same look.
Map<String, Object?> _addGenome(Map<String, Object?> json) {
  final pet = json['pet']! as Map;
  final born = pet['stage'] == 'egg'
      ? (pet['egg']! as Map)['laidAt']
      : pet['hatchedAt'];
  final seed =
      DateTime.parse(born! as String).microsecondsSinceEpoch & 0xFFFFFFFF;
  final genome = Genome.fromSeed(seed);
  return {
    ...json,
    'formatVersion': 5,
    'pet': {
      ...pet,
      'seed': seed,
      'genome': {
        'body': genome.body.name,
        'eyes': genome.eyes.name,
        'wings': genome.wings.name,
        'tail': genome.tail.name,
        'markings': genome.markings.name,
        'palette': genome.palette.name,
      },
    },
  };
}

/// Version 6 keeps the pet's line and adult form. A Juvenile or Adult from
/// before it gets the ones its saved growth stats and care quality earn.
Map<String, Object?> _addEvolution(Map<String, Object?> json) {
  final pet = json['pet']! as Map;
  final agility = pet['agility']! as int;
  final smarts = pet['smarts']! as int;
  final strength = pet['strength']! as int;
  final bond = pet['bond']! as int;
  final adult = pet['stage'] == 'adult';
  final line = adult || pet['stage'] == 'juvenile'
      ? Evolution.line(
          agility: agility,
          smarts: smarts,
          strength: strength,
          bond: bond,
        )
      : null;
  final form = adult
      ? Evolution.form(
          line: line!,
          careQuality: pet['juvenileCareQuality']! as int,
          agility: agility,
          smarts: smarts,
          strength: strength,
          bond: bond,
        )
      : null;
  return {
    ...json,
    'formatVersion': 6,
    'pet': {...pet, 'line': line?.name, 'form': form?.name},
  };
}

/// Version 7 keeps the latest stage the player has seen the pet grow into. A
/// pet from before it counts as seen as it is; hatching doesn't count, so an
/// egg starts from Hatchling.
Map<String, Object?> _addSeenStage(Map<String, Object?> json) {
  final pet = json['pet']! as Map;
  final stage = pet['stage'];
  return {
    ...json,
    'formatVersion': 7,
    'pet': {...pet, 'seenStage': stage == 'egg' ? 'hatchling' : stage},
  };
}

/// Version 8 keeps the day's plays of each minigame. There were no minigames
/// before it, so there are none yet.
Map<String, Object?> _addMinigamePlays(Map<String, Object?> json) => {
  ...json,
  'formatVersion': 8,
  'pet': {
    ...json['pet']! as Map,
    'minigamePlays': {'day': null, 'counts': <String, Object?>{}},
  },
};

/// Version 9 can hold an Elder. No pet could be one before it: an Adult old
/// enough becomes one in the game, so the player sees it happen.
Map<String, Object?> _addElder(Map<String, Object?> json) => {
  ...json,
  'formatVersion': 9,
};

/// Version 10 keeps whether the Elder has retired and waits for a goodbye. No
/// pet could retire before it.
Map<String, Object?> _addRetired(Map<String, Object?> json) => {
  ...json,
  'formatVersion': 10,
  'pet': {...json['pet']! as Map, 'retired': false},
};

/// [json] brought up to [saveFormatVersion] by running each step from its
/// own version on. Throws a [FormatException] for a version this build can't
/// read: missing, below 1, or newer than [saveFormatVersion].
Map<String, Object?> migrate(Map<String, Object?> json) {
  assert(migrations.length == saveFormatVersion - 1);
  final version = json['formatVersion'];
  if (version is! int || version < 1 || version > saveFormatVersion) {
    throw FormatException('Unsupported save format version', version);
  }
  var current = json;
  for (final step in migrations.skip(version - 1)) {
    current = step(current);
  }
  return current;
}
