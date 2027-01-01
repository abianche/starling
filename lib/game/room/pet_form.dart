import '../../art/creature.dart';
import '../../domain/pet_state.dart';

/// The form [pet] has in [stage], its own or an earlier one it went through. An
/// egg has the form it hatches into, and an Elder keeps its adult form.
CreatureForm petForm(PetState pet, LifeStage stage) => switch (stage) {
  LifeStage.egg || LifeStage.hatchling => CreatureForm.hatchling,
  LifeStage.fledgling => CreatureForm.fledgling,
  LifeStage.juvenile => switch (pet.line!) {
    Line.swift => CreatureForm.swift,
    Line.clever => CreatureForm.clever,
    Line.sturdy => CreatureForm.sturdy,
    Line.gentle => CreatureForm.gentle,
  },
  LifeStage.adult || LifeStage.elder => switch (pet.form!) {
    AdultForm.darter => CreatureForm.darter,
    AdultForm.scrapwing => CreatureForm.scrapwing,
    AdultForm.sage => CreatureForm.sage,
    AdultForm.muddle => CreatureForm.muddle,
    AdultForm.bulwark => CreatureForm.bulwark,
    AdultForm.brute => CreatureForm.brute,
    AdultForm.lumen => CreatureForm.lumen,
    AdultForm.mope => CreatureForm.mope,
    AdultForm.aurora => CreatureForm.aurora,
  },
};
