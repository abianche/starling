import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/domain/minigame.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/minigame_session.dart';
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

  ProviderContainer start(PetState pet) => ProviderContainer.test(
    overrides: [
      clockProvider.overrideWithValue(fake.clock),
      ...saveOverrides(repository: repository, loaded: loadedPet(pet, now)),
    ],
  );

  MinigameSession? session(ProviderContainer container) =>
      container.read(minigameSessionProvider);
  MinigameSessionNotifier notifier(ProviderContainer container) =>
      container.read(minigameSessionProvider.notifier);

  test('a finished run rewards the pet once and saves it', () {
    final container = start(raisedPet);
    notifier(container)
      ..openMenu()
      ..start(Minigame.memorySong)
      ..finish(0.5)
      ..finish(1);

    final results = session(container)! as MinigameResults;
    expect(
      (results.game, results.score, results.growth, results.coins),
      (Minigame.memorySong, 0.5, 3, 13),
    );
    final pet = container.read(petProvider);
    expect((pet.smarts, pet.coins), (3, raisedPet.coins + 13));
    expect(repository.saves.single.pet, pet);
  });

  test('the pet is brought up to date before it may refuse', () {
    // Energy drops by 1 every 15 minutes.
    final container = start(raisedPet.copyWith(energy: 20));
    fake.advance(const Duration(minutes: 15));
    notifier(container)
      ..openMenu()
      ..start(Minigame.tugOfWar);

    expect(
      session(container),
      isA<MinigameMenu>().having(
        (menu) => menu.refusal,
        'refusal',
        MinigameRefusal.lowEnergy,
      ),
    );
  });

  test('a game only starts from the menu', () {
    final container = start(raisedPet);
    notifier(container).start(Minigame.catchFruit);

    expect(session(container), isNull);
  });

  test('leaving a run gives nothing, and a late score is ignored', () {
    final container = start(raisedPet);
    notifier(container)
      ..openMenu()
      ..start(Minigame.catchFruit)
      ..close()
      ..finish(1);

    expect(session(container), isNull);
    expect(container.read(petProvider), raisedPet);
  });

  test('pausing outside a run does nothing', () {
    final container = start(raisedPet);
    notifier(container)
      ..pause()
      ..openMenu()
      ..pause();

    expect(session(container), isA<MinigameMenu>());
  });

  test('a pet that grows during a run has its moment after the results', () {
    final container = start(
      raisedPet.copyWith(
        hatchedAt: now.subtract(const Duration(days: 4, minutes: -1)),
      ),
    );
    notifier(container)
      ..openMenu()
      ..start(Minigame.catchFruit);
    fake.advance(const Duration(minutes: 2));
    container.read(petProvider.notifier).tick();
    expect(container.read(petProvider).stage, LifeStage.juvenile);
    expect(container.read(evolutionMomentProvider), isNull);

    notifier(container).finish(1);
    expect(container.read(evolutionMomentProvider), isNull);

    notifier(container).close();
    expect(container.read(evolutionMomentProvider), EvolutionPhase.growing);
  });
}
