import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/debug_edit.dart';
import 'package:starling/domain/pet_state.dart';

import 'raised_pet.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  final hatched = raisedPet;

  for (final need in Need.values) {
    test('sets ${need.name} alone and marks it low', () {
      final pet = DebugEdit.need(hatched, need, 10, now);

      for (final other in Need.values) {
        expect(pet.valueOf(other), other == need ? 10 : 100);
      }
      expect(pet.bondProgress.lowSince, {need: now});
    });
  }

  test('raising a low need unmarks it and gives no Bond', () {
    final low = DebugEdit.need(hatched, Need.mood, 10, now);
    final pet = DebugEdit.need(low, Need.mood, 80, now);

    expect(pet.bondProgress.lowSince, isEmpty);
    expect(pet.bond, 0);
  });

  test('sets the rest, starting a nap from its first minute', () {
    final napping = DebugEdit.rest(
      hatched.copyWith(rest: Rest.napping, napMinutes: 30),
      napping: true,
    );
    expect(napping.rest, Rest.napping);
    expect(napping.napMinutes, 0);

    final awake = DebugEdit.rest(
      hatched.copyWith(rest: Rest.night),
      napping: false,
    );
    expect(awake.rest, Rest.awake);
  });

  test('changes nothing about an egg', () {
    final egg = PetState.newEgg(now, seed: 1);

    expect(DebugEdit.need(egg, Need.mood, 10, now), egg);
    expect(DebugEdit.rest(egg, napping: true), egg);
    expect(DebugEdit.health(egg, DebugHealth.sick), egg);
  });

  test('every health can be set from every other', () {
    for (final from in DebugHealth.values) {
      for (final to in DebugHealth.values) {
        final pet = DebugEdit.health(DebugEdit.health(hatched, from), to);

        expect(DebugHealth.of(pet), to);
        expect(pet.sick, to != DebugHealth.well);
        expect(
          pet.sickness,
          SicknessProgress(medicine: to == DebugHealth.medicated),
        );
      }
    }
  });
}
