import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/domain/simulator.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';

import '../data/fake_save_repository.dart';
import 'fake_clock.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  late FakeClock fake;

  setUp(() => fake = FakeClock(now));

  ProviderContainer start([LoadResult loaded = const NoSave()]) =>
      ProviderContainer.test(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(loaded: loaded),
        ],
      );

  LoadResult savedAgo(Duration ago) => Loaded(
    Save(
      pet: PetState.newEgg(),
      lastSeen: now.subtract(ago),
      reminders: ReminderChoice.notAsked,
    ),
  );

  AwaySummary? note(ProviderContainer container) =>
      container.read(awayNoteProvider);

  group('at start', () {
    test('a new egg has no note', () {
      expect(note(start()), isNull);
    });

    test('a note appears from 30 minutes away', () {
      expect(note(start(savedAgo(const Duration(minutes: 10)))), isNull);
      expect(
        note(start(savedAgo(const Duration(minutes: 29, seconds: 59)))),
        isNull,
      );
      expect(
        note(start(savedAgo(const Duration(minutes: 30))))?.away,
        const Duration(minutes: 30),
      );
    });

    test('a save from the future has no note', () {
      expect(note(start(savedAgo(const Duration(hours: -2)))), isNull);
    });
  });

  group('on resume', () {
    late ProviderContainer container;

    setUp(() {
      container = start();
      note(container);
      container.read(petProvider.notifier).pause();
    });

    void resumeAfter(Duration away) {
      fake.advance(away);
      container.read(awayNoteProvider.notifier).resume();
    }

    test('10 minutes away catches up without a note', () {
      resumeAfter(const Duration(minutes: 10));

      expect(note(container), isNull);
      expect(container.read(petProvider).mood, 99);
    });

    test('2 hours away catches up with a note, until dismissed', () {
      resumeAfter(const Duration(hours: 2));

      expect(note(container)?.away, const Duration(hours: 2));
      expect(note(container)?.after, container.read(petProvider));

      container.read(awayNoteProvider.notifier).dismiss();
      expect(note(container), isNull);
    });

    test('a long absence simulates its last 48 hours', () {
      resumeAfter(const Duration(days: 5));

      expect(
        container.read(petProvider),
        Simulator.advance(
          PetState.newEgg(),
          fake.now.subtract(catchUpCap),
          fake.now,
        ),
      );
    });

    test('a clock moved backwards adds no time and no note', () {
      resumeAfter(const Duration(hours: -2));

      expect(note(container), isNull);
      expect(container.read(petProvider), PetState.newEgg());
    });

    test('a short absence keeps a note still open', () {
      resumeAfter(const Duration(hours: 2));
      final open = note(container);
      container.read(petProvider.notifier).pause();
      resumeAfter(const Duration(minutes: 5));

      expect(open, isNotNull);
      expect(note(container), same(open));
    });
  });

  testWidgets('doesn\'t tick while hidden, and ticks again after', (
    tester,
  ) async {
    final container = start();
    note(container);
    container.read(petProvider.notifier).pause();

    fake.advance(const Duration(hours: 2));
    await tester.pump(petTickInterval);
    expect(container.read(petProvider), PetState.newEgg());

    container.read(awayNoteProvider.notifier).resume();
    expect(note(container)?.away, const Duration(hours: 2));

    final fullness = container.read(petProvider).fullness;
    fake.advance(const Duration(minutes: 12));
    await tester.pump(petTickInterval);
    expect(container.read(petProvider).fullness, fullness - 1);
  });
}
