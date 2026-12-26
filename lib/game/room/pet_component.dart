import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/creature.dart';
import '../../domain/care.dart';
import '../../domain/genome.dart';
import '../../domain/pet_state.dart';
import '../../state/evolution_moment.dart';
import '../../state/pet.dart';
import 'pet_form.dart';
import 'pet_look.dart';
import 'pet_sprites.dart';

/// What the pet's sprites are drawn from.
typedef _Outfit = (Genome, CreatureForm);

/// One step of the evolution animation: the sprites to show, and for how many
/// seconds.
typedef _GrowthStep = (Map<PetLook, Sprite> sprites, double time);

/// The pet in the room. Shows its genome and form with the [PetLook] from
/// [petProvider] and cuddles it when tapped; a tapped egg is warmed and
/// wobbles.
///
/// A pet that grew into a stage the player hasn't seen keeps its old form until
/// [evolutionMomentProvider] starts the moment, then flickers into the new one.
class PetComponent extends SpriteGroupComponent<PetLook>
    with
        RiverpodComponentMixin,
        TapCallbacks,
        HasGameReference<RiverpodGameMixin> {
  PetComponent({super.position}) : super(anchor: Anchor.center);

  /// The genome and form being shown, or drawn to be shown next.
  late _Outfit _outfit;

  /// The sideways steps of a wobble in whole game pixels, so the egg stays on
  /// the pixel grid, and how long each one lasts in seconds.
  static const _wobbleSteps = [-2, 0, 2, 0, -1, 0, 1, 0];
  static const _wobbleStepTime = 0.05;

  late final double _restX = x;

  /// Seconds since the wobble started; null while still.
  double? _wobble;

  /// The stage the evolution animation being drawn or played leads to; null
  /// when there is none.
  LifeStage? _growingTo;

  /// The steps left of the evolution animation, and the seconds spent in the
  /// first of them.
  List<_GrowthStep> _growthSteps = const [];
  double _growthTime = 0;

  @override
  Future<void> onLoad() async {
    // [ref] works only once mounted; the game's own already does.
    final pet = game.ref.read(petProvider);
    await _wear(_outfitOf(pet));
    current = PetLook.of(pet);
  }

  @override
  void onMount() {
    // Registered before super.onMount, which subscribes them. `listen` rather
    // than `watch`, so a change doesn't rebuild the whole GameWidget.
    addToGameWidgetBuild(() {
      ref
        ..listen(
          petProvider.select(PetLook.of),
          (_, look) => current = look,
        )
        ..listen(
          petProvider.select(
            (pet) => (pet.genome, pet.stage, pet.seenStage, pet.line, pet.form),
          ),
          (_, _) => _refresh(),
        )
        ..listen(evolutionMomentProvider, (_, _) => _refresh());
    });
    super.onMount();
    // The pet may have changed while its sprites were drawn.
    current = PetLook.of(ref.read(petProvider));
    _refresh();
  }

  EvolutionPhase? get _phase => game.ref.read(evolutionMomentProvider);

  /// What [pet] wears: its new form only once it was seen growing into it.
  _Outfit _outfitOf(PetState pet) {
    final old = pet.grewUnseen && _phase != EvolutionPhase.announced;
    return (pet.genome, petForm(pet, old ? pet.seenStage : pet.stage));
  }

  /// Brings what is shown in line with the pet and the evolution moment.
  void _refresh() {
    final pet = ref.read(petProvider);
    // The pet is checked too: a new egg can be heard of here before the moment
    // it ends.
    final growing = pet.grewUnseen && _phase == EvolutionPhase.growing;
    if (!growing) {
      _growingTo = null;
      _growthSteps = const [];
    }
    final outfit = _outfitOf(pet);
    if (outfit != _outfit) unawaited(_wear(outfit));
    // Starts over if the pet grows again meanwhile.
    if (growing && _growingTo != pet.stage) unawaited(_grow(pet));
  }

  /// Shows the pet in [outfit], once its sprites are drawn.
  Future<void> _wear(_Outfit outfit) async {
    _outfit = outfit;
    final (genome, form) = outfit;
    final drawn = await petSprites(game.images, genome, form);
    // Another pet or form may have come in the meantime.
    if (_outfit == outfit && _growthSteps.isEmpty) sprites = drawn;
  }

  /// Plays the evolution animation from the form [pet] was last seen in to its own,
  /// once its sprites are drawn.
  Future<void> _grow(PetState pet) async {
    _growingTo = pet.stage;
    final from = petForm(pet, pet.seenStage);
    final to = petForm(pet, pet.stage);
    final before = await petSprites(game.images, pet.genome, from, glow: true);
    final after = await petSprites(game.images, pet.genome, to, glow: true);
    final grown = await petSprites(game.images, pet.genome, to);
    // The pet may have grown again, or a new egg replaced it, in the meantime.
    if (_growingTo != pet.stage) return;
    _growthTime = 0;
    // Under three changes back and forth a second, so it's safe for players
    // sensitive to flashes.
    _growthSteps = [
      (before, 0.5),
      (after, 0.25),
      (before, 0.25),
      (after, 0.25),
      (before, 0.25),
      (after, 0.5),
      // A look at the new form before it's announced.
      (grown, 0.6),
    ];
    sprites = before;
  }

  void _playGrowth(double dt) {
    if (_growthSteps.isEmpty) return;
    _growthTime += dt;
    while (_growthTime >= _growthSteps.first.$2) {
      _growthTime -= _growthSteps.first.$2;
      if (_growthSteps.length == 1) {
        _growthSteps = const [];
        ref.read(evolutionMomentProvider.notifier).announce();
        return;
      }
      _growthSteps = _growthSteps.sublist(1);
      sprites = _growthSteps.first.$1;
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (_phase == EvolutionPhase.growing) return;
    final notifier = ref.read(petProvider.notifier);
    if (ref.read(petProvider).isEgg) {
      _wobble = 0;
      notifier.warm();
    } else {
      notifier.care(CareAction.cuddle);
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _playGrowth(dt);
    final wobble = _wobble;
    if (wobble == null) return;
    final step = wobble ~/ _wobbleStepTime;
    final done = step >= _wobbleSteps.length;
    x = _restX + (done ? 0 : _wobbleSteps[step]);
    _wobble = done ? null : wobble + dt;
  }
}
