import 'package:flame/components.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/pet.dart';

/// The pet's room. Empty for now; the pet and furniture come in later issues.
class RoomComponent extends PositionComponent with RiverpodComponentMixin {
  RoomComponent({required super.size});

  /// Placeholder mirror of the pet's Fullness from [petProvider], to prove
  /// the wiring.
  int fullness = 0;

  @override
  void onMount() {
    // Registered before super.onMount, which subscribes it. `listen` rather
    // than `watch`, so a change doesn't rebuild the whole GameWidget.
    addToGameWidgetBuild(() {
      ref.listen(
        petProvider.select((pet) => pet.fullness),
        (_, value) => fullness = value,
      );
    });
    super.onMount();
    fullness = ref.read(petProvider).fullness;
  }
}
