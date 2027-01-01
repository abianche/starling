import 'genome.dart';

/// The life stages a pet goes through, in order.
enum LifeStage { egg, hatchling, fledgling, juvenile, adult, elder }

/// The lines a Juvenile can take, each picked by one growth stat.
enum Line { swift, clever, sturdy, gentle }

/// The forms an Adult can have: a well-cared-for and a scruffy one per line,
/// and the rare Aurora.
enum AdultForm {
  darter,
  scrapwing,
  sage,
  muddle,
  bulwark,
  brute,
  lumen,
  mope,
  aurora,
}

/// The lowest value a need or growth stat can hold.
const int statMin = 0;

/// The highest value a need or growth stat can hold.
const int statMax = 100;

/// The coins a freshly laid egg comes with.
const int startingCoins = 30;

/// Whether the pet is awake, napping or asleep for the night.
enum Rest { awake, napping, night }

/// The four needs, which drop over time.
enum Need { fullness, energy, mood, hygiene }

/// The minigames, each growing one stat: Agility, Smarts and Strength.
enum Minigame { catchFruit, memorySong, tugOfWar }

/// Progress a pet has made towards its next change in each need.
///
/// The drop counters are in quarter minutes, so a sleeping pet can decay at a
/// quarter of the awake rate. [energyGain] is the whole minutes slept towards
/// the next Energy point. A short advance never loses the progress it didn't
/// use.
class DecayProgress {
  const DecayProgress({
    this.fullness = 0,
    this.energy = 0,
    this.mood = 0,
    this.hygiene = 0,
    this.energyGain = 0,
  });

  final int fullness;
  final int energy;
  final int mood;
  final int hygiene;
  final int energyGain;

  @override
  bool operator ==(Object other) =>
      other is DecayProgress &&
      other.fullness == fullness &&
      other.energy == energy &&
      other.mood == mood &&
      other.hygiene == hygiene &&
      other.energyGain == energyGain;

  @override
  int get hashCode => Object.hash(fullness, energy, mood, hygiene, energyGain);

  @override
  String toString() =>
      'DecayProgress(fullness: $fullness, energy: $energy, mood: $mood, '
      'hygiene: $hygiene, energyGain: $energyGain)';
}

/// What the Bond rules remember between actions.
///
/// [lowSince] holds, for each need below the low mark, when it dropped there;
/// a need leaves it once it is back up or has been answered. [cuddleBond] is
/// the Bond cuddles have given on the local day [cuddleDay].
class BondProgress {
  const BondProgress({
    this.lowSince = const {},
    this.cuddleDay,
    this.cuddleBond = 0,
  });

  final Map<Need, DateTime> lowSince;

  /// The calendar date [cuddleBond] counts, as midnight UTC whatever the
  /// player's time zone; null before the first cuddle.
  final DateTime? cuddleDay;

  final int cuddleBond;

  @override
  bool operator ==(Object other) =>
      other is BondProgress &&
      other.cuddleDay == cuddleDay &&
      other.cuddleBond == cuddleBond &&
      other.lowSince.length == lowSince.length &&
      lowSince.entries.every((e) => other.lowSince[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    cuddleDay,
    cuddleBond,
    Object.hashAllUnordered(
      lowSince.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() =>
      'BondProgress(lowSince: $lowSince, cuddleDay: $cuddleDay, '
      'cuddleBond: $cuddleBond)';
}

/// The minutes counted towards care quality in the current life stage.
///
/// [minutes] is every minute of the stage, awake or asleep; [wellMinutes] the
/// ones during which all four needs stayed above the care mark.
class CareQualityProgress {
  const CareQualityProgress({this.minutes = 0, this.wellMinutes = 0});

  final int minutes;
  final int wellMinutes;

  @override
  bool operator ==(Object other) =>
      other is CareQualityProgress &&
      other.minutes == minutes &&
      other.wellMinutes == wellMinutes;

  @override
  int get hashCode => Object.hash(minutes, wellMinutes);

  @override
  String toString() =>
      'CareQualityProgress(minutes: $minutes, wellMinutes: $wellMinutes)';
}

/// What the sickness rules remember between minutes.
///
/// While well, [zeroMinutes] holds how long each need has been at 0 and
/// [lowHygieneMinutes] how long Hygiene has been below the sickness mark, in
/// unbroken minutes. While sick, [medicine] says whether medicine was given
/// and [sleptMinutes] the minutes slept since then.
class SicknessProgress {
  const SicknessProgress({
    this.zeroMinutes = const {},
    this.lowHygieneMinutes = 0,
    this.medicine = false,
    this.sleptMinutes = 0,
  });

  final Map<Need, int> zeroMinutes;
  final int lowHygieneMinutes;
  final bool medicine;
  final int sleptMinutes;

  @override
  bool operator ==(Object other) =>
      other is SicknessProgress &&
      other.lowHygieneMinutes == lowHygieneMinutes &&
      other.medicine == medicine &&
      other.sleptMinutes == sleptMinutes &&
      other.zeroMinutes.length == zeroMinutes.length &&
      zeroMinutes.entries.every((e) => other.zeroMinutes[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    lowHygieneMinutes,
    medicine,
    sleptMinutes,
    Object.hashAllUnordered(
      zeroMinutes.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() =>
      'SicknessProgress(zeroMinutes: $zeroMinutes, '
      'lowHygieneMinutes: $lowHygieneMinutes, medicine: $medicine, '
      'sleptMinutes: $sleptMinutes)';
}

/// How often each minigame was played on the local day [day].
class MinigamePlays {
  const MinigamePlays({this.day, this.counts = const {}});

  /// The calendar date, as midnight UTC whatever the player's time zone; null
  /// before the first play.
  final DateTime? day;

  final Map<Minigame, int> counts;

  @override
  bool operator ==(Object other) =>
      other is MinigamePlays &&
      other.day == day &&
      other.counts.length == counts.length &&
      counts.entries.every((e) => other.counts[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    day,
    Object.hashAllUnordered(
      counts.entries.map((e) => Object.hash(e.key, e.value)),
    ),
  );

  @override
  String toString() => 'MinigamePlays(day: $day, counts: $counts)';
}

/// How long an egg takes to hatch without any help.
const Duration eggHatchTime = Duration(minutes: 10);

/// How much sooner each warming tap makes the egg hatch.
const Duration warmTapTime = Duration(seconds: 5);

/// The most taps that count, 5 minutes in total.
const int maxWarmTaps = 60;

/// An egg on its way to hatching: when it was laid and the taps that have
/// warmed it so far.
class EggProgress {
  const EggProgress({required this.laidAt, this.warmTaps = 0});

  final DateTime laidAt;
  final int warmTaps;

  /// When the egg hatches if it gets no more taps.
  DateTime get hatchesAt => laidAt.add(eggHatchTime - warmTapTime * warmTaps);

  @override
  bool operator ==(Object other) =>
      other is EggProgress &&
      other.laidAt == laidAt &&
      other.warmTaps == warmTaps;

  @override
  int get hashCode => Object.hash(laidAt, warmTaps);

  @override
  String toString() => 'EggProgress(laidAt: $laidAt, warmTaps: $warmTaps)';
}

/// An immutable snapshot of one pet.
///
/// Needs (fullness, energy, mood, hygiene) drop over time; growth stats
/// (agility, smarts, strength, bond) only go up. Every value is clamped to
/// [statMin]–[statMax] on construction, and [coins] to 0 or more, so a rule
/// can add or subtract freely.
class PetState {
  PetState({
    required this.genome,
    required this.seed,
    required this.name,
    required int fullness,
    required int energy,
    required int mood,
    required int hygiene,
    required int agility,
    required int smarts,
    required int strength,
    required int bond,
    required this.stage,
    required this.egg,
    required this.hatchedAt,
    required this.rest,
    required this.sick,
    this.napMinutes = 0,
    this.decay = const DecayProgress(),
    this.bondProgress = const BondProgress(),
    this.careQuality = const CareQualityProgress(),
    this.juvenileCareQuality,
    this.line,
    this.form,
    this.seenStage = LifeStage.hatchling,
    this.sickness = const SicknessProgress(),
    this.minigamePlays = const MinigamePlays(),
    this.retired = false,
    int coins = 0,
  }) : coins = coins < 0 ? 0 : coins,
       fullness = _clamp(fullness),
       energy = _clamp(energy),
       mood = _clamp(mood),
       hygiene = _clamp(hygiene),
       agility = _clamp(agility),
       smarts = _clamp(smarts),
       strength = _clamp(strength),
       bond = _clamp(bond);

  /// An egg laid at [laidAt] with the genome of [seed]: unnamed, needs full,
  /// growth stats at zero, awake and well.
  factory PetState.newEgg(DateTime laidAt, {required int seed}) => PetState.egg(
    laidAt: laidAt,
    genome: Genome.fromSeed(seed),
    seed: seed,
  );

  /// An egg laid at [laidAt], with what it inherited if it has a parent: needs
  /// full, awake and well.
  factory PetState.egg({
    required DateTime laidAt,
    required Genome genome,
    required int? seed,
    String? name,
    int agility = statMin,
    int smarts = statMin,
    int strength = statMin,
    int bond = statMin,
    int coins = startingCoins,
  }) => PetState(
    genome: genome,
    seed: seed,
    name: name,
    fullness: statMax,
    energy: statMax,
    mood: statMax,
    hygiene: statMax,
    agility: agility,
    smarts: smarts,
    strength: strength,
    bond: bond,
    stage: LifeStage.egg,
    egg: EggProgress(laidAt: laidAt),
    hatchedAt: null,
    rest: Rest.awake,
    sick: false,
    coins: coins,
  );

  /// What the pet looks like, fixed for life. Cosmetic: no rule reads it.
  final Genome genome;

  /// The seed [genome] came from; null for a pet crossed from two others.
  final int? seed;

  /// The name the player gives after hatching ([needsName]), or the parent's;
  /// null until then.
  final String? name;

  final int fullness;
  final int energy;
  final int mood;
  final int hygiene;

  final int agility;
  final int smarts;
  final int strength;
  final int bond;

  final LifeStage stage;

  /// The progress towards hatching; null once hatched.
  final EggProgress? egg;

  /// When the egg hatched; null while the pet is still an egg.
  final DateTime? hatchedAt;

  final Rest rest;
  final bool sick;

  /// Minutes the current nap has lasted; 0 when not napping.
  final int napMinutes;

  bool get isEgg => stage == LifeStage.egg;

  /// Whether the pet has hatched and is waiting for the player to name it.
  bool get needsName => !isEgg && name == null;

  /// Whether the pet is napping or asleep for the night.
  bool get asleep => rest != Rest.awake;

  /// Minutes carried towards the next drop in each need.
  final DecayProgress decay;

  /// What the Bond rules remember: recent low needs and today's cuddles.
  final BondProgress bondProgress;

  /// The minutes counted towards care quality in the current stage.
  final CareQualityProgress careQuality;

  /// The care quality the pet finished its Juvenile stage with, from 0 to 100;
  /// null until it becomes an Adult.
  final int? juvenileCareQuality;

  /// The line it took on becoming a Juvenile, kept for life; null before.
  final Line? line;

  /// The form it grew into, which an Elder keeps; null until it becomes an
  /// Adult.
  final AdultForm? form;

  /// The latest stage the player has seen the pet grow into. Hatching has no
  /// such moment, as naming the pet marks it, so this starts at Hatchling.
  final LifeStage seenStage;

  /// Whether the pet has grown into a stage the player hasn't seen yet.
  bool get grewUnseen => seenStage.index < stage.index;

  /// What the sickness rules remember: neglect so far, or the cure.
  final SicknessProgress sickness;

  /// Today's plays of each minigame, for the diminishing returns.
  final MinigamePlays minigamePlays;

  /// Whether the Elder has laid its egg and waits for the player to say
  /// goodbye. Time does nothing to it meanwhile.
  final bool retired;

  /// The coins the player has to spend; never below 0, with no upper limit.
  final int coins;

  /// The current value of [need].
  int valueOf(Need need) => switch (need) {
    Need.fullness => fullness,
    Need.energy => energy,
    Need.mood => mood,
    Need.hygiene => hygiene,
  };

  /// A copy with the given fields replaced. Values are clamped again.
  ///
  /// [name], [hatchedAt], [juvenileCareQuality], [line] and [form] can only
  /// be set, not cleared: a pet never loses its name, un-hatches or grows
  /// younger. [egg] goes away when [stage] moves past the egg. [genome] and
  /// [seed] can't be changed.
  PetState copyWith({
    String? name,
    int? fullness,
    int? energy,
    int? mood,
    int? hygiene,
    int? agility,
    int? smarts,
    int? strength,
    int? bond,
    LifeStage? stage,
    EggProgress? egg,
    DateTime? hatchedAt,
    Rest? rest,
    bool? sick,
    int? napMinutes,
    DecayProgress? decay,
    BondProgress? bondProgress,
    CareQualityProgress? careQuality,
    int? juvenileCareQuality,
    Line? line,
    AdultForm? form,
    LifeStage? seenStage,
    SicknessProgress? sickness,
    MinigamePlays? minigamePlays,
    bool? retired,
    int? coins,
  }) => PetState(
    genome: genome,
    seed: seed,
    name: name ?? this.name,
    fullness: fullness ?? this.fullness,
    energy: energy ?? this.energy,
    mood: mood ?? this.mood,
    hygiene: hygiene ?? this.hygiene,
    agility: agility ?? this.agility,
    smarts: smarts ?? this.smarts,
    strength: strength ?? this.strength,
    bond: bond ?? this.bond,
    stage: stage ?? this.stage,
    egg: (stage ?? this.stage) == LifeStage.egg ? egg ?? this.egg : null,
    hatchedAt: hatchedAt ?? this.hatchedAt,
    rest: rest ?? this.rest,
    sick: sick ?? this.sick,
    napMinutes: napMinutes ?? this.napMinutes,
    decay: decay ?? this.decay,
    bondProgress: bondProgress ?? this.bondProgress,
    careQuality: careQuality ?? this.careQuality,
    juvenileCareQuality: juvenileCareQuality ?? this.juvenileCareQuality,
    line: line ?? this.line,
    form: form ?? this.form,
    seenStage: seenStage ?? this.seenStage,
    sickness: sickness ?? this.sickness,
    minigamePlays: minigamePlays ?? this.minigamePlays,
    retired: retired ?? this.retired,
    coins: coins ?? this.coins,
  );

  static int _clamp(int value) => value.clamp(statMin, statMax);

  @override
  bool operator ==(Object other) =>
      other is PetState &&
      other.genome == genome &&
      other.seed == seed &&
      other.name == name &&
      other.fullness == fullness &&
      other.energy == energy &&
      other.mood == mood &&
      other.hygiene == hygiene &&
      other.agility == agility &&
      other.smarts == smarts &&
      other.strength == strength &&
      other.bond == bond &&
      other.stage == stage &&
      other.egg == egg &&
      other.hatchedAt == hatchedAt &&
      other.rest == rest &&
      other.sick == sick &&
      other.napMinutes == napMinutes &&
      other.decay == decay &&
      other.bondProgress == bondProgress &&
      other.careQuality == careQuality &&
      other.juvenileCareQuality == juvenileCareQuality &&
      other.line == line &&
      other.form == form &&
      other.seenStage == seenStage &&
      other.sickness == sickness &&
      other.minigamePlays == minigamePlays &&
      other.retired == retired &&
      other.coins == coins;

  @override
  int get hashCode => Object.hashAll([
    genome,
    seed,
    name,
    fullness,
    energy,
    mood,
    hygiene,
    agility,
    smarts,
    strength,
    bond,
    stage,
    egg,
    hatchedAt,
    rest,
    sick,
    napMinutes,
    decay,
    bondProgress,
    careQuality,
    juvenileCareQuality,
    line,
    form,
    seenStage,
    sickness,
    minigamePlays,
    retired,
    coins,
  ]);

  @override
  String toString() =>
      'PetState($name, $genome, seed: $seed, $stage, fullness: $fullness, energy: $energy, '
      'mood: $mood, hygiene: $hygiene, agility: $agility, smarts: $smarts, '
      'strength: $strength, bond: $bond, egg: $egg, hatchedAt: $hatchedAt, '
      'rest: $rest, napMinutes: $napMinutes, sick: $sick, coins: $coins, '
      '$decay, $bondProgress, $careQuality, '
      'juvenileCareQuality: $juvenileCareQuality, line: $line, form: $form, '
      'seenStage: $seenStage, $minigamePlays, retired: $retired)';
}
