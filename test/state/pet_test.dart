import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';

import 'fake_clock.dart';

void main() {
  // Midday, so the pet is awake.
  final start = DateTime(2026, 12, 20, 12);
  late FakeClock fake;
  late ProviderContainer container;

  setUp(() {
    fake = FakeClock(start);
    container = ProviderContainer.test(
      overrides: [clockProvider.overrideWithValue(fake.clock)],
    );
  });

  Pet notifier() => container.read(petProvider.notifier);
  PetState pet() => container.read(petProvider);

  test('starts a new egg', () {
    expect(pet(), PetState.newEgg());
  });

  test('a tick 60 minutes later drops the needs as the simulator says', () {
    pet();
    fake.advance(const Duration(minutes: 60));
    notifier().tick();

    expect(pet(), Simulator.advance(PetState.newEgg(), start, fake.now));
    expect(pet().fullness, 95);
    expect(pet().energy, 96);
    expect(pet().mood, 94);
    expect(pet().hygiene, 97);
  });

  test('split ticks give the same pet as one long advance', () {
    pet();
    for (var i = 0; i < 120; i++) {
      fake.advance(const Duration(seconds: 30));
      notifier().tick();
    }

    expect(pet(), Simulator.advance(PetState.newEgg(), start, fake.now));
  });

  test('feeding catches up to now, then gives the meal', () {
    pet();
    fake.advance(const Duration(minutes: 60));

    final result = notifier().care(CareAction.meal);

    expect(result, isA<CareDone>());
    expect(pet().fullness, 100);
    expect(pet().hygiene, 92);
    expect(pet().mood, 94);
  });

  test('a refused action reports why and keeps the pet', () {
    pet();
    final result = notifier().care(CareAction.medicine);

    expect(result, isA<CareRejected>());
    expect((result as CareRejected).reason, CareRejection.notSick);
    expect(pet(), PetState.newEgg());
  });

  test('naps and wakes', () {
    pet();
    fake.advance(const Duration(minutes: 60));

    notifier().startNap();
    expect(pet().rest, Rest.napping);
    expect(notifier().care(CareAction.snack), isA<CareRejected>());

    notifier().wake();
    expect(pet().rest, Rest.awake);
  });

  test('a long gap simulates only the last 48 hours', () {
    pet();
    fake.advance(const Duration(days: 5));
    notifier().tick();

    expect(
      pet(),
      Simulator.advance(
        PetState.newEgg(),
        fake.now.subtract(catchUpCap),
        fake.now,
      ),
    );
  });

  test('a clock moved backwards adds no time', () {
    pet();
    fake.advance(const Duration(minutes: -60));
    notifier().tick();

    expect(pet(), PetState.newEgg());
  });

  test('a clock moved back and forward again adds no time', () {
    pet();
    fake.advance(const Duration(minutes: -60));
    notifier().tick();
    fake.advance(const Duration(minutes: 60));
    notifier().tick();

    expect(pet(), PetState.newEgg());
  });

  testWidgets('ticks on its own as the clock moves', (tester) async {
    // Inside testWidgets the periodic timer runs on the fake async clock.
    final fake = FakeClock(start);
    final container = ProviderContainer.test(
      overrides: [clockProvider.overrideWithValue(fake.clock)],
    );
    container.read(petProvider);

    fake.advance(const Duration(minutes: 12));
    await tester.pump(petTickInterval);

    expect(container.read(petProvider).fullness, 99);
  });
}
