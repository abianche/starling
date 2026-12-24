import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/pet_name.dart';
import 'package:starling/domain/pet_state.dart';

import 'raised_pet.dart';

void main() {
  test('an empty or blank name is rejected', () {
    expect(PetName.parse(''), isNull);
    expect(PetName.parse(' \t\n '), isNull);
  });

  test('a 12-character name is accepted, a 13-character one is not', () {
    expect(PetName.parse('a' * 12), 'a' * 12);
    expect(PetName.parse('a' * 13), isNull);
  });

  test('spaces around the name are trimmed and don\'t count', () {
    expect(PetName.parse('  ${'a' * 12}  '), 'a' * 12);
    expect(PetName.parse(' Mr Pip '), 'Mr Pip');
  });

  test('an emoji or an accented letter counts as one character', () {
    expect(PetName.parse('👨‍👩‍👧' * 12), isNotNull);
    expect(PetName.parse('e\u0301' * 12), isNotNull);
    expect(PetName.parse('👨‍👩‍👧' * 13), isNull);
  });

  test('only a hatched pet without a name can be named', () {
    final now = DateTime.utc(2026, 12, 20);
    final egg = PetState.newEgg(now, seed: 1);
    final hatched = egg.copyWith(stage: LifeStage.hatchling, hatchedAt: now);

    expect(PetName.give(egg, 'Pip'), egg);
    expect(PetName.give(hatched, 'Pip').name, 'Pip');
    expect(PetName.give(hatched, ' '), hatched);
    expect(PetName.give(raisedPet, 'Other').name, 'Pip');
  });
}
