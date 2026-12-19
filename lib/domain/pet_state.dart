/// The life stages a pet goes through, in order.
enum LifeStage { egg, hatchling, fledgling, juvenile, adult }

/// The lowest value a need or growth stat can hold.
const int statMin = 0;

/// The highest value a need or growth stat can hold.
const int statMax = 100;

/// Minutes a pet has spent towards its next drop in each need.
///
/// The simulator adds to these every minute and lowers a need when its
/// counter reaches that need's interval, so a short advance never loses the
/// minutes it didn't use.
class DecayProgress {
  const DecayProgress({
    this.fullness = 0,
    this.energy = 0,
    this.mood = 0,
    this.hygiene = 0,
  });

  final int fullness;
  final int energy;
  final int mood;
  final int hygiene;

  @override
  bool operator ==(Object other) =>
      other is DecayProgress &&
      other.fullness == fullness &&
      other.energy == energy &&
      other.mood == mood &&
      other.hygiene == hygiene;

  @override
  int get hashCode => Object.hash(fullness, energy, mood, hygiene);

  @override
  String toString() =>
      'DecayProgress(fullness: $fullness, energy: $energy, mood: $mood, '
      'hygiene: $hygiene)';
}

/// An immutable snapshot of one pet.
///
/// Needs (fullness, energy, mood, hygiene) drop over time; growth stats
/// (agility, smarts, strength, bond) only go up. Every value is clamped to
/// [statMin]–[statMax] on construction, so a rule can add or subtract freely.
class PetState {
  PetState({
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
    required this.hatchedAt,
    required this.asleep,
    required this.sick,
    this.decay = const DecayProgress(),
  }) : fullness = _clamp(fullness),
       energy = _clamp(energy),
       mood = _clamp(mood),
       hygiene = _clamp(hygiene),
       agility = _clamp(agility),
       smarts = _clamp(smarts),
       strength = _clamp(strength),
       bond = _clamp(bond);

  /// A freshly laid egg: unnamed, needs full, growth stats at zero, awake and
  /// well.
  factory PetState.newEgg() => PetState(
    name: null,
    fullness: statMax,
    energy: statMax,
    mood: statMax,
    hygiene: statMax,
    agility: statMin,
    smarts: statMin,
    strength: statMin,
    bond: statMin,
    stage: LifeStage.egg,
    hatchedAt: null,
    asleep: false,
    sick: false,
  );

  /// The name the player gives on hatching; null while the pet is an egg.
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

  /// When the egg hatched; null while the pet is still an egg.
  final DateTime? hatchedAt;

  final bool asleep;
  final bool sick;

  /// Minutes carried towards the next drop in each need.
  final DecayProgress decay;

  /// A copy with the given fields replaced. Values are clamped again.
  ///
  /// [name] and [hatchedAt] can only be set, not cleared: a pet never loses
  /// its name or un-hatches.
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
    DateTime? hatchedAt,
    bool? asleep,
    bool? sick,
    DecayProgress? decay,
  }) => PetState(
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
    hatchedAt: hatchedAt ?? this.hatchedAt,
    asleep: asleep ?? this.asleep,
    sick: sick ?? this.sick,
    decay: decay ?? this.decay,
  );

  static int _clamp(int value) => value.clamp(statMin, statMax);

  @override
  bool operator ==(Object other) =>
      other is PetState &&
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
      other.hatchedAt == hatchedAt &&
      other.asleep == asleep &&
      other.sick == sick &&
      other.decay == decay;

  @override
  int get hashCode => Object.hash(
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
    hatchedAt,
    asleep,
    sick,
    decay,
  );

  @override
  String toString() =>
      'PetState($name, $stage, fullness: $fullness, energy: $energy, '
      'mood: $mood, hygiene: $hygiene, agility: $agility, smarts: $smarts, '
      'strength: $strength, bond: $bond, hatchedAt: $hatchedAt, '
      'asleep: $asleep, sick: $sick, $decay)';
}
