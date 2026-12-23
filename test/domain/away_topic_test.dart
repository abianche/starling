import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/away_topic.dart';
import 'package:starling/domain/pet_state.dart';

import 'raised_pet.dart';

void main() {
  final well = raisedPet;
  final sick = well.copyWith(sick: true, fullness: 0);

  test('sickness comes before low needs, awake or asleep', () {
    expect(AwayTopic.of(sick), AwayTopic.needsMedicine);
    expect(
      AwayTopic.of(sick.copyWith(rest: Rest.night)),
      AwayTopic.needsMedicine,
    );
  });

  test('a sick pet given medicine needs rest', () {
    expect(
      AwayTopic.of(
        sick.copyWith(sickness: const SicknessProgress(medicine: true)),
      ),
      AwayTopic.needsRest,
    );
  });

  test('a sleeping pet has no topic, even with a low need', () {
    for (final rest in [Rest.napping, Rest.night]) {
      expect(AwayTopic.of(well.copyWith(rest: rest, fullness: 0)), isNull);
    }
  });

  test('each need is low below 25', () {
    expect(AwayTopic.of(well.copyWith(fullness: 24)), AwayTopic.lowFullness);
    expect(AwayTopic.of(well.copyWith(energy: 24)), AwayTopic.lowEnergy);
    expect(AwayTopic.of(well.copyWith(mood: 24)), AwayTopic.lowMood);
    expect(AwayTopic.of(well.copyWith(hygiene: 24)), AwayTopic.lowHygiene);
    expect(
      AwayTopic.of(
        well.copyWith(fullness: 25, energy: 25, mood: 25, hygiene: 25),
      ),
      AwayTopic.well,
    );
  });

  test('the lowest low need wins, the first of equals', () {
    expect(
      AwayTopic.of(well.copyWith(fullness: 20, mood: 5, hygiene: 10)),
      AwayTopic.lowMood,
    );
    expect(
      AwayTopic.of(well.copyWith(energy: 0, hygiene: 0)),
      AwayTopic.lowEnergy,
    );
  });
}
