import 'dart:async';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/creature.dart';
import '../../domain/care.dart';
import '../../domain/genome.dart';
import '../../state/pet.dart';
import 'pet_look.dart';
import 'pet_sprites.dart';

/// The pet in the room. Shows its genome with the [PetLook] from [petProvider] and cuddles
/// it when tapped; a tapped egg is warmed and wobbles.
///
/// Every stage after the egg draws the same placeholder adult until the stages get their
/// own sprites.
class PetComponent extends SpriteGroupComponent<PetLook>
    with
        RiverpodComponentMixin,
        TapCallbacks,
        HasGameReference<RiverpodGameMixin> {
  PetComponent({super.position}) : super(anchor: Anchor.center);

  /// The genome being shown, or drawn to be shown next.
  late Genome _genome;

  /// The sideways steps of a wobble in whole game pixels, so the egg stays on
  /// the pixel grid, and how long each one lasts in seconds.
  static const _wobbleSteps = [-2, 0, 2, 0, -1, 0, 1, 0];
  static const _wobbleStepTime = 0.05;

  late final double _restX = x;

  /// Seconds since the wobble started; null while still.
  double? _wobble;

  @override
  Future<void> onLoad() async {
    // [ref] works only once mounted; the game's own already does.
    final pet = game.ref.read(petProvider);
    await _wear(pet.genome);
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
          petProvider.select((pet) => pet.genome),
          (_, genome) => unawaited(_wear(genome)),
        );
    });
    super.onMount();
    // The pet may have changed while its sprites were drawn.
    final pet = ref.read(petProvider);
    current = PetLook.of(pet);
    if (pet.genome != _genome) unawaited(_wear(pet.genome));
  }

  /// Shows the pet with [genome], once its sprites are drawn.
  Future<void> _wear(Genome genome) async {
    _genome = genome;
    final drawn = await petSprites(game.images, genome, CreatureForm.sage);
    // Another pet may have come in the meantime.
    if (_genome == genome) sprites = drawn;
  }

  @override
  void onTapUp(TapUpEvent event) {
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
    final wobble = _wobble;
    if (wobble == null) return;
    final step = wobble ~/ _wobbleStepTime;
    final done = step >= _wobbleSteps.length;
    x = _restX + (done ? 0 : _wobbleSteps[step]);
    _wobble = done ? null : wobble + dt;
  }
}
