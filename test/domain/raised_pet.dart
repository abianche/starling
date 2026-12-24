import 'package:starling/domain/pet_state.dart';

/// A named Fledgling with full needs, awake and well, whose needs drop at the
/// normal rate. It has no hatch time, so it stays in its stage however far a
/// test moves time.
final raisedPet =
    PetState.newEgg(
      DateTime.utc(2026, 12, 1),
      seed: 1,
    ).copyWith(
      name: 'Pip',
      stage: LifeStage.fledgling,
      seenStage: LifeStage.fledgling,
    );
