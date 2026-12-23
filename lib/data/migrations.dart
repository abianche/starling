/// The save format version this build writes.
const int saveFormatVersion = 4;

/// A step that turns a save of one format version into the next.
typedef Migration = Map<String, Object?> Function(Map<String, Object?> json);

/// The migration steps, in order: `migrations[i]` turns version `i + 1` into
/// `i + 2`. A released version is never edited; a format change bumps
/// [saveFormatVersion] and adds its step here.
const List<Migration> migrations = [
  _addReminders,
  _addJuvenileCareQuality,
  _addEgg,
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
