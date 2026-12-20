import 'package:flame/components.dart';

import 'pet_component.dart';

/// The pet's room: the pet in the middle. Furniture comes in later issues.
class RoomComponent extends PositionComponent {
  RoomComponent({required super.size});

  @override
  Future<void> onLoad() async {
    await add(PetComponent(position: size / 2));
  }
}
