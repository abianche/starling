import 'package:flame/components.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pet_state.dart';
import '../../state/pet.dart';
import '../starling_game.dart';
import 'pet_component.dart';

/// What the room's window shows; each one has its own picture of the room.
enum RoomTime {
  day,
  night;

  /// Night only while [pet] sleeps for the night, not while it naps.
  static RoomTime of(PetState pet) => pet.rest == Rest.night ? night : day;
}

/// The pet's room, with the pet standing on its floor.
class RoomComponent extends SpriteGroupComponent<RoomTime>
    with RiverpodComponentMixin, HasGameReference<StarlingGame> {
  RoomComponent({required Vector2 super.size});

  /// The middle of the pet. Above the middle of the room, because the care
  /// buttons need more space than the need bars.
  static final Vector2 petPosition = Vector2(90, 136);

  @override
  Future<void> onLoad() async {
    sprites = {
      for (final time in RoomTime.values)
        time: await game.loadSprite('room/${time.name}.png'),
    };
    // [ref] works only once mounted; the game's own already does.
    current = RoomTime.of(game.ref.read(petProvider));
    await add(PetComponent(position: petPosition));
  }

  @override
  void onMount() {
    addToGameWidgetBuild(
      () => ref.listen(
        petProvider.select(RoomTime.of),
        (_, time) {
          current = time;
          game.backdrop.showRoom(sprite!.image);
        },
      ),
    );
    super.onMount();
    // The pet may have fallen asleep while the pictures were loaded.
    current = RoomTime.of(ref.read(petProvider));
    game.backdrop.showRoom(sprite!.image);
  }
}
