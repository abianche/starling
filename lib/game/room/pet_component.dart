import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../art/creature.dart';
import '../../domain/care.dart';
import '../../domain/genome.dart';
import '../../state/pet.dart';
import 'pet_look.dart';
import 'pet_sprites.dart';

/// The pet in the room. Shows its [PetLook] from [petProvider] and cuddles
/// it when tapped; a tapped egg is warmed and wobbles.
///
/// Every stage after the egg draws the same placeholder adult until the stages get their
/// own sprites.
class PetComponent extends SpriteGroupComponent<PetLook>
    with RiverpodComponentMixin, TapCallbacks, HasGameReference<FlameGame> {
  PetComponent({super.position}) : super(anchor: Anchor.center);

  /// Every pet looks the same until each one carries its own genome.
  static const _genome = Genome(
    body: BodyGene.round,
    eyes: EyesGene.round,
    wings: WingsGene.folded,
    tail: TailGene.short,
    markings: MarkingsGene.speckles,
    palette: PaletteGene.moss,
  );

  /// The sideways steps of a wobble in whole game pixels, so the egg stays on
  /// the pixel grid, and how long each one lasts in seconds.
  static const _wobbleSteps = [-2, 0, 2, 0, -1, 0, 1, 0];
  static const _wobbleStepTime = 0.05;

  late final double _restX = x;

  /// Seconds since the wobble started; null while still.
  double? _wobble;

  @override
  Future<void> onLoad() async {
    sprites = await petSprites(game.images, _genome, CreatureForm.sage);
    // Mounting needs a sprite; the pet's own look is read once [ref] works,
    // in onMount, before the first frame.
    current = PetLook.idle;
  }

  @override
  void onMount() {
    // Registered before super.onMount, which subscribes it. `listen` rather
    // than `watch`, so a change doesn't rebuild the whole GameWidget.
    addToGameWidgetBuild(() {
      ref.listen(
        petProvider.select(PetLook.of),
        (_, look) => current = look,
      );
    });
    super.onMount();
    current = PetLook.of(ref.read(petProvider));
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
