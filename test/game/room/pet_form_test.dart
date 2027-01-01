import 'package:flutter_test/flutter_test.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/room/pet_form.dart';

import '../../domain/raised_pet.dart';

void main() {
  final adult = raisedPet.copyWith(
    stage: LifeStage.adult,
    line: Line.clever,
    form: AdultForm.sage,
  );

  test('a pet has the form of the stage asked for, past ones too', () {
    expect(petForm(adult, LifeStage.hatchling), CreatureForm.hatchling);
    expect(petForm(adult, LifeStage.fledgling), CreatureForm.fledgling);
    expect(petForm(adult, LifeStage.juvenile), CreatureForm.clever);
    expect(petForm(adult, LifeStage.adult), CreatureForm.sage);
    expect(petForm(adult, LifeStage.elder), CreatureForm.sage);
  });

  test('every line and adult form is drawn as itself', () {
    for (final line in Line.values) {
      final form = petForm(adult.copyWith(line: line), LifeStage.juvenile);
      expect(form.name, line.name);
    }
    for (final value in AdultForm.values) {
      final form = petForm(adult.copyWith(form: value), LifeStage.adult);
      expect(form.name, value.name);
    }
  });
}
