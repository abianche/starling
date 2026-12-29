import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/seeded_random.dart';
import 'package:starling/state/egg_seed.dart';
import 'package:starling/state/save.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/state/save_warning.dart';

import '../data/fake_save_repository.dart';
import 'fake_clock.dart';
import '../domain/raised_pet.dart';

void main() {
  // Midday, so the pet is awake.
  final start = DateTime(2026, 12, 20, 12);
  late FakeClock fake;
  late FakeSaveRepository repository;
  late ProviderContainer container;

  setUp(() {
    fake = FakeClock(start);
    repository = FakeSaveRepository();
    container = ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(fake.clock),
        ...saveOverrides(
          repository: repository,
          loaded: loadedPet(raisedPet, start),
        ),
      ],
    );
  });

  Pet notifier() => container.read(petProvider.notifier);
  PetState pet() => container.read(petProvider);

  group('a new game', () {
    late ProviderContainer container;
    PetState pet() => container.read(petProvider);
    Pet notifier() => container.read(petProvider.notifier);

    setUp(() {
      container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(repository: repository),
        ],
      );
    });

    test('each new egg gets its own seed and genome', () {
      final seeds = [7, 8].iterator;
      final container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          saveRepositoryProvider.overrideWithValue(repository),
          loadedSaveProvider.overrideWithValue(const NoSave()),
          eggSeedProvider.overrideWithValue(
            () => (seeds..moveNext()).current,
          ),
        ],
      );
      final first = container.read(petProvider);
      expect((first.seed, first.genome), (7, Genome.fromSeed(7)));

      container.read(petProvider.notifier).startOver();
      final second = container.read(petProvider);
      expect((second.seed, second.genome), (8, Genome.fromSeed(8)));
      expect(second.genome, isNot(first.genome));
      expect(repository.saves.last.pet, second);
    });

    test('random seeds are in range and differ', () {
      final next = ProviderContainer.test().read(eggSeedProvider);
      final seeds = {for (var i = 0; i < 100; i++) next()};
      expect(seeds, everyElement(inInclusiveRange(0, SeededRandom.maxSeed)));
      expect(seeds.length, greaterThan(90));
    });

    test('starts with an egg laid now', () {
      expect(pet(), PetState.newEgg(start, seed: 1));
    });

    test('saves the new egg at once, so a restart keeps it', () {
      final egg = pet();

      expect(repository.saves.single.pet, egg);
      expect(repository.saves.single.lastSeen, start);
    });

    test('each tap warms the egg and is saved', () {
      pet();
      notifier()
        ..warm()
        ..warm();

      expect(pet().egg!.warmTaps, 2);
      // The new egg, then each tap.
      expect(repository.saves, hasLength(3));
      expect(repository.saves.last.pet, pet());
    });

    test('a hatched pet takes one valid name, which is saved', () {
      pet();
      fake.advance(const Duration(minutes: 10));

      notifier().giveName('   ');
      expect(pet().needsName, isTrue);

      notifier().giveName(' Pip ');
      expect(pet().name, 'Pip');
      expect(repository.saves.last.pet.name, 'Pip');

      notifier().giveName('Other');
      expect(pet().name, 'Pip');
    });
  });

  test('a tick 60 minutes later drops the needs as the simulator says', () {
    pet();
    fake.advance(const Duration(minutes: 60));
    notifier().tick();

    expect(pet(), Simulator.advance(raisedPet, start, fake.now));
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

    expect(pet(), Simulator.advance(raisedPet, start, fake.now));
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
    expect(pet(), raisedPet);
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
        raisedPet,
        fake.now.subtract(catchUpCap),
        fake.now,
      ),
    );
  });

  test('a clock moved backwards adds no time', () {
    pet();
    fake.advance(const Duration(minutes: -60));
    notifier().tick();

    expect(pet(), raisedPet);
  });

  test('a clock moved back and forward again adds no time', () {
    pet();
    fake.advance(const Duration(minutes: -60));
    notifier().tick();
    fake.advance(const Duration(minutes: 60));
    notifier().tick();

    expect(pet(), raisedPet);
  });

  group('saving', () {
    test('every action saves the pet at the clock\'s time', () {
      pet();
      fake.advance(const Duration(minutes: 60));

      notifier().care(CareAction.meal);
      expect(
        repository.saves.last,
        Save(
          pet: pet(),
          lastSeen: fake.now,
          reminders: ReminderChoice.notAsked,
        ),
      );

      notifier().startNap();
      expect(repository.saves.last.pet.rest, Rest.napping);

      notifier().wake();
      expect(repository.saves.last.pet.rest, Rest.awake);

      notifier().care(CareAction.medicine);
      expect(repository.saves, hasLength(4));
    });

    test('ticks alone don\'t save', () {
      pet();
      fake.advance(const Duration(minutes: 60));
      notifier().tick();

      expect(repository.saves, isEmpty);
    });

    test('save catches up to now, then saves', () async {
      pet();
      fake.advance(const Duration(minutes: 60));

      await notifier().save();

      expect(
        repository.saves.single,
        Save(
          pet: Simulator.advance(raisedPet, start, fake.now),
          lastSeen: fake.now,
          reminders: ReminderChoice.notAsked,
        ),
      );
    });
  });

  group('a failed save', () {
    late List<Object> reported;
    bool warned() => container.read(saveWarningProvider);

    setUp(() {
      reported = [];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) => reported.add(details.exception);
      addTearDown(() => FlutterError.onError = previous);
      pet();
      repository.full = true;
    });

    test('warns, is reported and keeps the pet in memory', () async {
      fake.advance(const Duration(minutes: 60));
      notifier().care(CareAction.meal);
      final fed = pet();
      await pumpEventQueue();

      expect(warned(), isTrue);
      expect(reported.single, isA<FileSystemException>());
      expect(pet(), fed);
      expect(pet().fullness, 100);
      expect(repository.saves, isEmpty);
    });

    test('is retried by the next save, which takes the warning back', () async {
      notifier().care(CareAction.cuddle);
      await pumpEventQueue();
      repository.full = false;
      notifier().startNap();
      await pumpEventQueue();

      expect(repository.saves.single.pet, pet());
      expect(repository.saves.single.pet.bond, 1);
      expect(warned(), isFalse);
    });

    test('warns once until a save works', () async {
      await notifier().save();
      container.read(saveWarningProvider.notifier).dismiss();
      await notifier().save();
      expect(warned(), isFalse);
      expect(reported, hasLength(2));

      repository.full = false;
      await notifier().save();
      repository.full = true;
      await notifier().save();
      expect(warned(), isTrue);
    });

    test('of a new egg warns too', () async {
      final container = ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(repository: repository),
        ],
      );
      final egg = container.read(petProvider);
      await pumpEventQueue();

      expect(container.read(saveWarningProvider), isTrue);
      expect(container.read(petProvider), egg);
    });
  });

  group('starting', () {
    ProviderContainer startWith(LoadResult loaded) => ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(fake.clock),
        ...saveOverrides(loaded: loaded),
      ],
    );

    test('from a save catches up the time since lastSeen', () {
      final saved = raisedPet.copyWith(name: 'Pip', coins: 12);
      final lastSeen = start.subtract(const Duration(hours: 2));

      final container = startWith(
        Loaded(
          Save(
            pet: saved,
            lastSeen: lastSeen,
            reminders: ReminderChoice.notAsked,
          ),
        ),
      );

      expect(
        container.read(petProvider),
        Simulator.advance(saved, lastSeen, start),
      );
      expect(container.read(petProvider).name, 'Pip');
    });

    test('from a save seen in the future waits for the clock', () {
      final saved = raisedPet.copyWith(name: 'Pip');
      final lastSeen = start.add(const Duration(minutes: 30));
      final container = startWith(
        Loaded(
          Save(
            pet: saved,
            lastSeen: lastSeen,
            reminders: ReminderChoice.notAsked,
          ),
        ),
      );
      expect(container.read(petProvider), saved);

      fake.advance(const Duration(minutes: 40));
      container.read(petProvider.notifier).tick();

      expect(
        container.read(petProvider),
        Simulator.advance(saved, lastSeen, fake.now),
      );
    });

    test('from an unreadable save has no pet', () {
      final container = startWith(const Unreadable(FormatException()));

      expect(
        () => container.read(petProvider),
        throwsA(
          isA<ProviderException>().having(
            (e) => e.exception,
            'exception',
            isA<StateError>(),
          ),
        ),
      );
    });
  });

  testWidgets('ticks on its own as the clock moves', (tester) async {
    // Inside testWidgets the periodic timer runs on the fake async clock.
    final fake = FakeClock(start);
    final container = ProviderContainer.test(
      overrides: [
        clockProvider.overrideWithValue(fake.clock),
        ...saveOverrides(loaded: loadedPet(raisedPet, start)),
      ],
    );
    container.read(petProvider);

    fake.advance(const Duration(minutes: 12));
    await tester.pump(petTickInterval);

    expect(container.read(petProvider).fullness, 99);
  });
}
