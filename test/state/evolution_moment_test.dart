import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/pet.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import 'fake_clock.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  late FakeClock fake;
  late FakeSaveRepository repository;

  setUp(() {
    fake = FakeClock(now);
    repository = FakeSaveRepository();
  });

  /// A named pet that hatched [age] before [now], last seen as [stage].
  PetState hatched(Duration age, LifeStage stage) => raisedPet.copyWith(
    stage: stage,
    seenStage: stage,
    hatchedAt: now.subtract(age),
  );

  ProviderContainer start(LoadResult loaded) => ProviderContainer.test(
    overrides: [
      clockProvider.overrideWithValue(fake.clock),
      ...saveOverrides(repository: repository, loaded: loaded),
    ],
  );

  EvolutionPhase? phase(ProviderContainer container) =>
      container.read(evolutionMomentProvider);
  Pet pet(ProviderContainer container) => container.read(petProvider.notifier);

  test('starts when the pet grows, and ends when the player closes it', () {
    final container = start(
      loadedPet(hatched(const Duration(hours: 23), LifeStage.hatchling), now),
    );
    expect(phase(container), isNull);

    fake.advance(const Duration(hours: 2));
    pet(container).tick();
    expect(container.read(petProvider).stage, LifeStage.fledgling);
    expect(phase(container), EvolutionPhase.growing);

    final moment = container.read(evolutionMomentProvider.notifier)..announce();
    expect(phase(container), EvolutionPhase.announced);

    moment.dismiss(LifeStage.fledgling);
    expect(phase(container), isNull);
    expect(repository.saves.last.pet.seenStage, LifeStage.fledgling);
  });

  test('an evolution while away shows at the next start, again if the app '
      'closed before the player saw it, and then never again', () {
    // Ten days away: from Fledgling through Juvenile to Adult.
    final saved = loadedPet(
      hatched(const Duration(days: 12), LifeStage.fledgling),
      now.subtract(const Duration(days: 10)),
    );
    final first = start(saved);
    expect(first.read(petProvider).stage, LifeStage.adult);
    expect(phase(first), EvolutionPhase.growing);
    pet(first).save();

    final second = start(Loaded(repository.saves.last));
    expect(phase(second), EvolutionPhase.growing);
    second.read(evolutionMomentProvider.notifier)
      ..announce()
      ..dismiss(LifeStage.adult);

    expect(phase(start(Loaded(repository.saves.last))), isNull);
  });

  test('a pet that grew again before the player closed it gets another', () {
    final container = start(
      loadedPet(hatched(const Duration(days: 5), LifeStage.fledgling), now),
    );
    fake.advance(const Duration(minutes: 1));
    pet(container).tick();
    final moment = container.read(evolutionMomentProvider.notifier)..announce();
    expect(container.read(petProvider).stage, LifeStage.juvenile);

    fake.advance(const Duration(days: 7));
    moment.dismiss(LifeStage.juvenile);

    expect(container.read(petProvider).stage, LifeStage.adult);
    expect(phase(container), EvolutionPhase.growing);
  });

  test('a pet that grows while the last stage is announced starts over', () {
    final container = start(
      loadedPet(hatched(const Duration(days: 5), LifeStage.juvenile), now),
    );
    pet(container).edit(
      (pet, _) => pet.copyWith(
        line: Line.swift,
        seenStage: LifeStage.fledgling,
      ),
    );
    container.read(evolutionMomentProvider.notifier).announce();
    expect(phase(container), EvolutionPhase.announced);

    fake.advance(const Duration(days: 7));
    pet(container).tick();

    expect(container.read(petProvider).stage, LifeStage.adult);
    expect(container.read(petProvider).seenStage, LifeStage.fledgling);
    expect(phase(container), EvolutionPhase.growing);
  });

  test('hatching has no moment, and a later stage waits for the name', () {
    final egg = PetState.newEgg(now, seed: 1);
    final container = start(loadedPet(egg, now));
    fake.advance(const Duration(minutes: 10));
    pet(container).tick();
    expect(container.read(petProvider).stage, LifeStage.hatchling);
    expect(phase(container), isNull);

    fake.advance(const Duration(days: 2));
    pet(container).tick();
    expect(container.read(petProvider).stage, LifeStage.fledgling);
    expect(phase(container), isNull);

    pet(container).giveName('Pip');
    expect(phase(container), EvolutionPhase.growing);
  });
}
