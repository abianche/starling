import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/growth.dart';
import 'package:starling/domain/look_ahead.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/domain/sleep.dart';

void main() {
  // Off the minute, so hatching falls inside a simulator step.
  final laid = DateTime(2026, 12, 20, 12, 0, 20);
  final egg = PetState.newEgg(laid, seed: 1);
  DateTime after(Duration time) => laid.add(time);
  const second = Duration(seconds: 1);

  PetState warmed(int taps, {DateTime? at}) {
    var pet = egg;
    for (var i = 0; i < taps; i++) {
      pet = Growth.warm(pet, at ?? laid);
    }
    return pet;
  }

  test('hatches 10 minutes after it is laid', () {
    final due = after(const Duration(minutes: 10));

    expect(Simulator.advance(egg, laid, due.subtract(second)), egg);
    final pet = Simulator.advance(egg, laid, due);
    expect(pet.stage, LifeStage.hatchling);
    expect(pet.hatchedAt, due);
    expect(pet.egg, isNull);
    expect(pet.needsName, isTrue);
  });

  test('a pet keeps its genome for life, and it changes nothing else', () {
    // Three weeks with some care, from egg to Adult.
    List<PetState> live(int seed) {
      var pet = PetState.newEgg(laid, seed: seed);
      final moments = [pet];
      for (var day = 0; day < 21; day++) {
        final from = laid.add(Duration(days: day));
        pet = Simulator.advance(pet, from, from.add(const Duration(days: 1)));
        for (final action in CareAction.values) {
          if (Care.apply(pet, action, from.add(const Duration(days: 1)))
              case CareDone(pet: final cared)) {
            pet = cared;
          }
        }
        moments.add(pet);
      }
      return moments;
    }

    final one = live(1), two = live(2);

    expect({for (final pet in one) pet.stage}, hasLength(greaterThan(3)));
    expect(one.last.stage, LifeStage.adult);
    expect({for (final pet in one) pet.genome}, {Genome.fromSeed(1)});
    expect({for (final pet in one) pet.seed}, {1});
    // Everything but the look is the same.
    String rest(PetState pet) => '$pet'
        .replaceFirst('${pet.genome}', '')
        .replaceFirst('seed: ${pet.seed}', '');
    expect(two.map(rest), one.map(rest));
  });

  test('hatches after 5 minutes with 60 taps, and more taps add nothing', () {
    final due = after(const Duration(minutes: 5));

    for (final taps in [60, 80]) {
      final pet = warmed(taps);
      expect(Simulator.advance(pet, laid, due.subtract(second)).isEgg, isTrue);
      expect(Simulator.advance(pet, laid, due).hatchedAt, due);
    }
  });

  test('each tap takes 5 seconds off', () {
    expect(
      warmed(3).egg!.hatchesAt,
      after(const Duration(minutes: 9, seconds: 45)),
    );
  });

  test('the tap that reaches the time hatches it at once', () {
    final now = after(const Duration(minutes: 9, seconds: 55));

    expect(warmed(1, at: now).hatchedAt, now);
    expect(warmed(1, at: now.subtract(second)).isEgg, isTrue);
  });

  test('warming a hatched pet changes nothing', () {
    final pet = Growth.hatch(egg, laid);

    expect(Growth.warm(pet, laid), same(pet));
  });

  test('needs start to drop only once it hatches', () {
    final due = after(const Duration(minutes: 10));
    final later = due.add(const Duration(hours: 1));

    expect(
      Simulator.advance(egg, laid, later),
      Simulator.advance(Growth.hatch(egg, due), due, later),
    );
    expect(Simulator.advance(egg, laid, later).fullness, 90);
  });

  test('split advances agree with one long one', () {
    final end = after(const Duration(minutes: 30));
    var split = egg;
    for (var t = laid; t.isBefore(end); t = t.add(const Duration(seconds: 7))) {
      final next = t.add(const Duration(seconds: 7));
      split = Simulator.advance(split, t, next.isAfter(end) ? end : next);
    }

    expect(split, Simulator.advance(egg, laid, end));
  });

  test('after an absence past the cap it hatched when it was due', () {
    final pet = CatchUp.run(egg, laid, after(const Duration(days: 5))).after;

    expect(pet.hatchedAt, after(const Duration(minutes: 10)));
    expect(pet.stage, LifeStage.juvenile);
  });

  test('stays awake at night, then sleeps once hatched', () {
    final bedtime = DateTime(2026, 12, 20, 22, 30);
    final late = PetState.newEgg(bedtime, seed: 1);

    expect(
      Simulator.advance(
        late,
        bedtime,
        bedtime.add(const Duration(minutes: 9)),
      ).rest,
      Rest.awake,
    );
    expect(
      Simulator.advance(
        late,
        bedtime,
        bedtime.add(const Duration(minutes: 11)),
      ).rest,
      Rest.night,
    );
  });

  test('refuses care and naps', () {
    for (final action in CareAction.values) {
      final result = Care.apply(egg.copyWith(sick: true), action, laid);
      expect((result as CareRejected).reason, CareRejection.egg);
    }
    final tired = egg.copyWith(energy: 10);
    expect(Sleep.startNap(tired, laid), same(tired));
  });

  test('the look-ahead counts needs from the hatch', () {
    final due = after(const Duration(minutes: 10));

    expect(
      LookAhead.nextNeed(egg, laid),
      LookAhead.nextNeed(Growth.hatch(egg, due), due),
    );
  });
}
