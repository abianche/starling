import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/minigame.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/goodbye.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/pet.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import 'fake_clock.dart';

void main() {
  final now = DateTime(2026, 12, 30, 12);
  late FakeClock fake;
  late FakeSaveRepository repository;

  setUp(() {
    fake = FakeClock(now);
    repository = FakeSaveRepository();
  });

  /// A pet that hatched [age] before [now], last seen as [seen].
  PetState aged(Duration age, {LifeStage seen = LifeStage.elder}) =>
      raisedPet.copyWith(
        stage: seen,
        seenStage: seen,
        line: Line.gentle,
        form: AdultForm.lumen,
        hatchedAt: now.subtract(age),
        bond: 60,
      );

  ProviderContainer start(LoadResult loaded) => ProviderContainer.test(
    overrides: [
      clockProvider.overrideWithValue(fake.clock),
      ...saveOverrides(repository: repository, loaded: loaded),
    ],
  );

  bool due(ProviderContainer container) => container.read(goodbyeProvider);
  PetState pet(ProviderContainer container) => container.read(petProvider);

  test('comes on day 28, and ends with an egg laid at that moment', () {
    final container = start(
      loadedPet(aged(const Duration(days: 27, hours: 23)), now),
    );
    expect(due(container), isFalse);

    fake.advance(const Duration(hours: 1));
    container.read(petProvider.notifier).tick();
    expect(due(container), isTrue);

    // The egg doesn't warm while the player reads.
    fake.advance(const Duration(hours: 5));
    container.read(goodbyeProvider.notifier).close();

    expect(due(container), isFalse);
    final egg = pet(container);
    expect(egg.egg, EggProgress(laidAt: fake.now));
    expect(egg.name, 'Pip');
    expect(egg.genome, raisedPet.genome);
    expect(egg.bond, 10);
    expect(repository.saves.last.pet, egg);
  });

  test('shows again if the app closed before it, weeks later too', () async {
    final first = start(
      loadedPet(
        aged(const Duration(days: 40)),
        now.subtract(const Duration(days: 20)),
      ),
    );
    expect(due(first), isTrue);
    await first.read(petProvider.notifier).save();

    fake.advance(const Duration(days: 60));
    final second = start(Loaded(repository.saves.last));
    expect(due(second), isTrue);
    second.read(goodbyeProvider.notifier).close();
    expect(pet(second).isEgg, isTrue);
    expect(second.read(awayNoteProvider), isNull);

    await second.read(petProvider.notifier).save();
    final third = start(Loaded(repository.saves.last));
    expect(due(third), isFalse);
    expect(pet(third).isEgg, isTrue);
  });

  test('waits for the evolution moment', () {
    final container = start(
      loadedPet(aged(const Duration(days: 30), seen: LifeStage.adult), now),
    );
    fake.advance(const Duration(minutes: 1));
    container.read(petProvider.notifier).tick();
    expect(pet(container).retired, isTrue);
    expect(container.read(evolutionMomentProvider), EvolutionPhase.growing);
    expect(due(container), isFalse);

    container.read(evolutionMomentProvider.notifier)
      ..announce()
      ..dismiss(LifeStage.elder);
    expect(due(container), isTrue);
  });

  test('waits for the player to be done with a minigame', () {
    final container = start(
      loadedPet(aged(const Duration(days: 27, hours: 23)), now),
    );
    final session = container.read(minigameSessionProvider.notifier)
      ..openMenu();
    fake.advance(const Duration(hours: 2));
    container.read(petProvider.notifier).tick();
    expect(pet(container).retired, isTrue);
    expect(due(container), isFalse);

    session.close();
    expect(due(container), isTrue);
  });

  test('a run it retires in still counts, but no new one starts', () {
    final container = start(
      loadedPet(aged(const Duration(days: 27, hours: 23)), now),
    );
    final session = container.read(minigameSessionProvider.notifier)
      ..openMenu()
      ..start(Minigame.memorySong);
    fake.advance(const Duration(hours: 2));
    session.finish(1);

    expect(pet(container).retired, isTrue);
    expect(pet(container).smarts, 6);
    expect(pet(container).coins, raisedPet.coins + 20);
    expect(due(container), isFalse);

    session
      ..close()
      ..openMenu()
      ..start(Minigame.memorySong);
    expect(
      container.read(minigameSessionProvider),
      isA<MinigameMenu>().having(
        (menu) => menu.refusal,
        'refusal',
        MinigameRefusal.retired,
      ),
    );
  });

  test('closing it does nothing to a pet that has not retired', () {
    final container = start(loadedPet(aged(const Duration(days: 26)), now));
    container.read(goodbyeProvider.notifier).close();

    expect(pet(container).stage, LifeStage.elder);
  });
}
