import '../domain/genome.dart';
import '../domain/pet_state.dart';
import 'migrations.dart';
import 'save.dart';

/// Turns a [Save] into the JSON of the current format version and back.
///
/// Times are stored as UTC instants and read back in local time, so a change
/// of time zone doesn't change how long the pet was away. The days
/// of the daily limits are calendar dates at midnight UTC and stay in UTC.
abstract final class SaveCodec {
  static Map<String, Object?> encode(Save save) => {
    'formatVersion': saveFormatVersion,
    'lastSeen': _time(save.lastSeen),
    'reminders': save.reminders.name,
    'pet': _pet(save.pet),
  };

  /// Reads [json] of any format version up to [saveFormatVersion], migrating
  /// it first. Throws if it isn't a save this version can read.
  static Save decode(Object? json) {
    final current = migrate(_map(json));
    return Save(
      lastSeen: _readTime(current['lastSeen']),
      reminders: ReminderChoice.values.byName(current['reminders'] as String),
      pet: _readPet(_map(current['pet'])),
    );
  }

  static Map<String, Object?> _pet(PetState pet) => {
    'seed': pet.seed,
    'genome': {
      'body': pet.genome.body.name,
      'eyes': pet.genome.eyes.name,
      'wings': pet.genome.wings.name,
      'tail': pet.genome.tail.name,
      'markings': pet.genome.markings.name,
      'palette': pet.genome.palette.name,
    },
    'name': pet.name,
    'fullness': pet.fullness,
    'energy': pet.energy,
    'mood': pet.mood,
    'hygiene': pet.hygiene,
    'agility': pet.agility,
    'smarts': pet.smarts,
    'strength': pet.strength,
    'bond': pet.bond,
    'stage': pet.stage.name,
    'egg': switch (pet.egg) {
      final egg? => {'laidAt': _time(egg.laidAt), 'warmTaps': egg.warmTaps},
      null => null,
    },
    'hatchedAt': _optionalTime(pet.hatchedAt),
    'rest': pet.rest.name,
    'sick': pet.sick,
    'napMinutes': pet.napMinutes,
    'coins': pet.coins,
    'decay': {
      'fullness': pet.decay.fullness,
      'energy': pet.decay.energy,
      'mood': pet.decay.mood,
      'hygiene': pet.decay.hygiene,
      'energyGain': pet.decay.energyGain,
    },
    'bondProgress': {
      'lowSince': {
        for (final MapEntry(:key, :value) in pet.bondProgress.lowSince.entries)
          key.name: _time(value),
      },
      'cuddleDay': _optionalTime(pet.bondProgress.cuddleDay),
      'cuddleBond': pet.bondProgress.cuddleBond,
    },
    'careQuality': {
      'minutes': pet.careQuality.minutes,
      'wellMinutes': pet.careQuality.wellMinutes,
    },
    'juvenileCareQuality': pet.juvenileCareQuality,
    'line': pet.line?.name,
    'form': pet.form?.name,
    'seenStage': pet.seenStage.name,
    'sickness': {
      'zeroMinutes': {
        for (final MapEntry(:key, :value) in pet.sickness.zeroMinutes.entries)
          key.name: value,
      },
      'lowHygieneMinutes': pet.sickness.lowHygieneMinutes,
      'medicine': pet.sickness.medicine,
      'sleptMinutes': pet.sickness.sleptMinutes,
    },
    'minigamePlays': {
      'day': _optionalDate(pet.minigamePlays.day),
      'counts': {
        for (final MapEntry(:key, :value) in pet.minigamePlays.counts.entries)
          key.name: value,
      },
    },
    'retired': pet.retired,
  };

  static PetState _readPet(Map<String, Object?> json) {
    final decay = _map(json['decay']);
    final bond = _map(json['bondProgress']);
    final care = _map(json['careQuality']);
    final sickness = _map(json['sickness']);
    final plays = _map(json['minigamePlays']);
    final stage = LifeStage.values.byName(json['stage'] as String);
    return PetState(
      genome: _readGenome(_map(json['genome'])),
      seed: json['seed'] as int?,
      name: json['name'] as String?,
      fullness: json['fullness'] as int,
      energy: json['energy'] as int,
      mood: json['mood'] as int,
      hygiene: json['hygiene'] as int,
      agility: json['agility'] as int,
      smarts: json['smarts'] as int,
      strength: json['strength'] as int,
      bond: json['bond'] as int,
      stage: stage,
      egg: stage == LifeStage.egg ? _readEgg(_map(json['egg'])) : null,
      hatchedAt: _readOptionalTime(json['hatchedAt']),
      rest: Rest.values.byName(json['rest'] as String),
      sick: json['sick'] as bool,
      napMinutes: json['napMinutes'] as int,
      coins: json['coins'] as int,
      decay: DecayProgress(
        fullness: decay['fullness'] as int,
        energy: decay['energy'] as int,
        mood: decay['mood'] as int,
        hygiene: decay['hygiene'] as int,
        energyGain: decay['energyGain'] as int,
      ),
      bondProgress: BondProgress(
        lowSince: {
          for (final MapEntry(:key, :value) in _map(bond['lowSince']).entries)
            Need.values.byName(key): _readTime(value),
        },
        cuddleDay: _readOptionalDay(bond['cuddleDay']),
        cuddleBond: bond['cuddleBond'] as int,
      ),
      careQuality: CareQualityProgress(
        minutes: care['minutes'] as int,
        wellMinutes: care['wellMinutes'] as int,
      ),
      juvenileCareQuality: json['juvenileCareQuality'] as int?,
      line: switch (json['line']) {
        final line? => Line.values.byName(line as String),
        null => null,
      },
      form: switch (json['form']) {
        final form? => AdultForm.values.byName(form as String),
        null => null,
      },
      seenStage: LifeStage.values.byName(json['seenStage'] as String),
      sickness: SicknessProgress(
        zeroMinutes: {
          for (final MapEntry(:key, :value) in _map(
            sickness['zeroMinutes'],
          ).entries)
            Need.values.byName(key): value as int,
        },
        lowHygieneMinutes: sickness['lowHygieneMinutes'] as int,
        medicine: sickness['medicine'] as bool,
        sleptMinutes: sickness['sleptMinutes'] as int,
      ),
      minigamePlays: MinigamePlays(
        day: _readOptionalDate(plays['day']),
        counts: {
          for (final MapEntry(:key, :value) in _map(plays['counts']).entries)
            Minigame.values.byName(key): value as int,
        },
      ),
      retired: json['retired'] as bool,
    );
  }

  static Genome _readGenome(Map<String, Object?> json) => Genome(
    body: BodyGene.values.byName(json['body'] as String),
    eyes: EyesGene.values.byName(json['eyes'] as String),
    wings: WingsGene.values.byName(json['wings'] as String),
    tail: TailGene.values.byName(json['tail'] as String),
    markings: MarkingsGene.values.byName(json['markings'] as String),
    palette: PaletteGene.values.byName(json['palette'] as String),
  );

  static EggProgress _readEgg(Map<String, Object?> json) => EggProgress(
    laidAt: _readTime(json['laidAt']),
    warmTaps: json['warmTaps'] as int,
  );

  static Map<String, Object?> _map(Object? json) =>
      (json as Map).cast<String, Object?>();

  static String _time(DateTime time) => time.toUtc().toIso8601String();

  static String? _optionalTime(DateTime? time) =>
      time == null ? null : _time(time);

  static DateTime _readTime(Object? json) {
    final time = DateTime.parse(json as String);
    if (!time.isUtc) throw FormatException('Not a UTC time', json);
    return time.toLocal();
  }

  static DateTime? _readOptionalTime(Object? json) =>
      json == null ? null : _readTime(json);

  /// A calendar date at midnight UTC, not turned into local time: that would
  /// make it another day, or one that never compares equal.
  static DateTime? _readOptionalDay(Object? json) =>
      json == null ? null : DateTime.parse(json as String);

  /// [day], a date at midnight UTC, as `yyyy-mm-dd`.
  static String? _optionalDate(DateTime? day) =>
      day?.toIso8601String().substring(0, 10);

  static DateTime? _readOptionalDate(Object? json) =>
      json == null ? null : DateTime.parse('${json as String}T00:00:00Z');
}
