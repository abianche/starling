import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/debug_edit.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/debug_tools.dart';
import 'package:starling/state/flavor.dart';
import 'package:starling/state/pet.dart';

import '../data/fake_save_repository.dart';
import 'fake_clock.dart';
import '../domain/raised_pet.dart';

void main() {
  final noon = DateTime(2026, 12, 20, 12);
  late FakeClock device;
  late FakeSaveRepository repository;

  setUp(() {
    device = FakeClock(noon);
    repository = FakeSaveRepository();
  });

  ProviderContainer start({
    LoadResult? loaded,
    String flavor = 'development',
  }) {
    final container = ProviderContainer.test(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        deviceClockProvider.overrideWithValue(device.clock),
        ...saveOverrides(
          repository: repository,
          loaded: loaded ?? loadedPet(raisedPet, device.now),
        ),
      ],
    );
    container.read(petProvider);
    return container;
  }

  PetState pet(ProviderContainer container) => container.read(petProvider);
  DateTime now(ProviderContainer container) => container.read(clockProvider)();
  DebugTools tools(ProviderContainer container) =>
      container.read(debugToolsProvider);

  test('jumping 2 hours advances the pet 2 hours, with the away note', () {
    final container = start();
    tools(container).jump(const Duration(hours: 2));

    final later = noon.add(const Duration(hours: 2));
    final expected = Simulator.advance(raisedPet, noon, later);
    expect(now(container), later);
    expect(pet(container), expected);
    expect(container.read(awayNoteProvider)?.away, const Duration(hours: 2));
    expect(
      repository.saves.last,
      Save(
        pet: expected,
        lastSeen: later,
        reminders: ReminderChoice.notAsked,
      ),
    );
  });

  test('jumping 10 minutes shows no note', () {
    final container = start();
    tools(container).jump(const Duration(minutes: 10));

    expect(pet(container).mood, 99);
    expect(container.read(awayNoteProvider), isNull);
  });

  test('time since the last tick isn\'t part of the jump', () {
    final container = start();
    device.advance(const Duration(minutes: 25));
    tools(container).jump(const Duration(minutes: 10));

    expect(container.read(awayNoteProvider), isNull);
    expect(now(container), noon.add(const Duration(minutes: 35)));
  });

  test('jumping to bedtime puts the pet to sleep', () {
    final container = start();
    tools(container).jumpToBedtime();

    expect(now(container), DateTime(2026, 12, 20, 22));
    expect(pet(container).rest, Rest.night);
  });

  test("jumping to bedtime and wake-up follows an Elder's longer night", () {
    final container = start(
      loaded: loadedPet(raisedPet.copyWith(stage: LifeStage.elder), noon),
    );

    tools(container).jumpToBedtime();
    expect(now(container), DateTime(2026, 12, 20, 21));
    expect(pet(container).rest, Rest.night);

    tools(container).jumpToWakeUp();
    expect(now(container), DateTime(2026, 12, 21, 8));
    expect(pet(container).rest, Rest.awake);
  });

  test('jumping to the wake-up at 23:00 leaves the pet awake', () {
    device.now = DateTime(2026, 12, 20, 23, 0, 12, 345);
    final container = start();
    container.read(petProvider.notifier).tick();
    tools(container).jumpToWakeUp();

    expect(now(container), DateTime(2026, 12, 21, 7));
    expect(pet(container).rest, Rest.awake);
  });

  test('setting the state changes the pet and saves it', () {
    final container = start();
    tools(container)
      ..setNeed(Need.hygiene, 12)
      ..setCoins(7)
      ..setNapping(true)
      ..setHealth(DebugHealth.medicated);

    expect(pet(container).hygiene, 12);
    expect(pet(container).coins, 7);
    expect(pet(container).rest, Rest.napping);
    expect(DebugHealth.of(pet(container)), DebugHealth.medicated);
    expect(repository.saves, hasLength(4));
    expect(
      repository.saves.last,
      Save(
        pet: pet(container),
        lastSeen: noon,
        reminders: ReminderChoice.notAsked,
      ),
    );

    tools(container)
      ..setNapping(false)
      ..setHealth(DebugHealth.well);
    expect(pet(container).rest, Rest.awake);
    expect(pet(container).sick, isFalse);
  });

  test('a reset lays a new egg at the device\'s time, which keeps ageing', () {
    final container = start();
    tools(container)
      ..setCoins(500)
      ..jump(const Duration(hours: 12))
      ..reset();

    expect(now(container), noon);
    expect(pet(container), PetState.newEgg(noon, seed: 1));
    expect(container.read(awayNoteProvider), isNull);
    expect(
      repository.saves.last,
      Save(
        pet: PetState.newEgg(noon, seed: 1),
        lastSeen: noon,
        reminders: ReminderChoice.notAsked,
      ),
    );

    device.advance(const Duration(minutes: 10));
    container.read(petProvider.notifier).tick();
    expect(pet(container).stage, LifeStage.hatchling);
  });

  group('time speed', () {
    void tickAfter(ProviderContainer container, Duration time) {
      device.advance(time);
      container.read(petProvider.notifier).tick();
    }

    test('at ×60 a real minute advances the pet one hour', () {
      final container = start();
      tools(container).setSpeed(60);
      tickAfter(container, const Duration(minutes: 1));

      final later = noon.add(const Duration(hours: 1));
      expect(now(container), later);
      expect(pet(container), Simulator.advance(raisedPet, noon, later));
    });

    test('at ×1440 an egg is an Adult in 12 real minutes', () {
      final container = start(loaded: const NoSave());
      tools(container).setSpeed(1440);
      for (var minute = 0; minute < 12; minute++) {
        tickAfter(container, const Duration(minutes: 1));
      }

      expect(pet(container).stage, LifeStage.adult);
      expect(pet(container).form, isNotNull);
    });

    test('changing it never moves the clock by itself', () {
      final container = start();
      tools(container).setSpeed(60);
      device.advance(const Duration(minutes: 1));
      tools(container).jump(const Duration(minutes: 10));
      tools(container).setSpeed(1);
      expect(now(container), noon.add(const Duration(minutes: 70)));

      device.advance(const Duration(minutes: 1));
      expect(now(container), noon.add(const Duration(minutes: 71)));
    });

    test('time away runs at the same speed, and is saved so', () async {
      final container = start();
      tools(container).setSpeed(60);
      container.read(petProvider.notifier).pause();
      device.advance(const Duration(minutes: 2));
      container.read(awayNoteProvider.notifier).resume();
      await container.read(petProvider.notifier).save();

      expect(container.read(awayNoteProvider)?.away, const Duration(hours: 2));
      expect(
        repository.saves.last.lastSeen,
        noon.add(const Duration(hours: 2)),
      );
    });

    test('a restart goes on from the save at normal speed', () {
      final first = start();
      tools(first).setSpeed(1440);
      device.advance(const Duration(minutes: 1));
      unawaited(first.read(petProvider.notifier).save());
      final saved = repository.saves.last;
      first.dispose();

      final container = start(loaded: Loaded(saved));
      expect(container.read(gameTimeProvider).speed, 1);
      device.advance(const Duration(minutes: 1));
      expect(now(container), noon.add(const Duration(days: 1, minutes: 1)));
    });

    test('a new egg starts at the device\'s time and keeps the speed', () {
      final container = start();
      tools(container).setSpeed(60);
      device.advance(const Duration(minutes: 1));
      tools(container).reset();

      expect(now(container), device.now);
      expect(pet(container).egg!.laidAt, device.now);
      tickAfter(container, const Duration(seconds: 10));
      expect(pet(container).stage, LifeStage.hatchling);
    });
  });

  group('a restart', () {
    late Save saved;

    setUp(() {
      final container = start();
      tools(container).jump(const Duration(hours: 2));
      saved = repository.saves.last;
      container.dispose();
      device.advance(const Duration(minutes: 5));
    });

    for (final flavor in ['development', 'production']) {
      test('after a jump keeps the pet ageing in $flavor', () {
        final container = start(loaded: Loaded(saved), flavor: flavor);
        expect(now(container), saved.lastSeen);
        expect(pet(container), saved.pet);

        device.advance(const Duration(minutes: 12));
        container.read(petProvider.notifier).tick();

        expect(pet(container).fullness, saved.pet.fullness - 1);
      });
    }

    test('once the device has passed the jump follows its clock', () {
      device.advance(const Duration(hours: 5));
      final container = start(loaded: Loaded(saved));

      expect(now(container), device.now);
    });
  });
}
