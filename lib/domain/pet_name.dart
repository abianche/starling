import 'package:characters/characters.dart';

import 'pet_state.dart';

/// The longest name, in characters as the player sees them.
const int nameMaxLength = 12;

/// The name the player gives the pet once it has hatched.
abstract final class PetName {
  /// [input] as a name: trimmed, 1 to [nameMaxLength] characters; null if it
  /// can't be one.
  static String? parse(String input) {
    final name = input.trim();
    return name.isEmpty || name.characters.length > nameMaxLength ? null : name;
  }

  /// [pet] named [input]. Unchanged if [input] can't be a name, or if the pet
  /// isn't waiting for one ([PetState.needsName]).
  static PetState give(PetState pet, String input) =>
      pet.needsName ? pet.copyWith(name: parse(input)) : pet;
}
