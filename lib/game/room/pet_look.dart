import '../../domain/pet_state.dart';

/// Mood at or above which the pet looks happy.
const int happyMood = 75;

/// Mood below which the pet looks sad.
const int sadMood = 25;

/// How the pet looks; each one has its own sprite.
enum PetLook {
  egg,
  idle,
  happy,
  sad,
  asleep,
  sick;

  /// The look for [pet]: an egg until it hatches, then sick first, then asleep
  /// (nap or night), then by Mood.
  static PetLook of(PetState pet) => switch (pet) {
    PetState(isEgg: true) => egg,
    PetState(sick: true) => sick,
    PetState(asleep: true) => asleep,
    PetState(:final mood) when mood >= happyMood => happy,
    PetState(:final mood) when mood < sadMood => sad,
    _ => idle,
  };
}
