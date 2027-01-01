import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/care.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/debug_tools.dart';
import 'package:starling/state/flavor.dart';
import 'package:starling/state/goodbye.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/state/reminder_offer.dart';
import 'package:starling/state/reminders.dart';
import 'package:starling/ui/reminder_text.dart';

import '../data/fake_save_repository.dart';
import '../services/fake_notifications.dart';
import 'fake_clock.dart';
import '../domain/raised_pet.dart';

void main() {
  final noon = DateTime(2026, 12, 20, 12);
  late FakeClock device;
  late FakeSaveRepository repository;
  late FakeNotifications notifications;

  setUp(() {
    device = FakeClock(noon);
    repository = FakeSaveRepository();
    notifications = FakeNotifications();
  });

  /// Starts from a save made [ago] with [choice], not asked by default.
  ProviderContainer start({
    ReminderChoice choice = ReminderChoice.notAsked,
    PetState? pet,
    Duration ago = Duration.zero,
    String flavor = 'production',
    ReminderTextBuilder text = reminderText,
  }) {
    final container = ProviderContainer.test(
      overrides: [
        flavorProvider.overrideWithValue(flavor),
        deviceClockProvider.overrideWithValue(device.clock),
        notificationsProvider.overrideWithValue(notifications),
        reminderTextProvider.overrideWithValue(text),
        ...saveOverrides(
          repository: repository,
          loaded: Loaded(
            Save(
              pet: pet ?? raisedPet,
              lastSeen: noon.subtract(ago),
              reminders: choice,
            ),
          ),
        ),
      ],
    );
    container.listen(petProvider, (_, _) {});
    container.listen(reminderOfferProvider, (_, _) {});
    return container;
  }

  Pet pet(ProviderContainer container) => container.read(petProvider.notifier);

  group('scheduling', () {
    final hungry = raisedPet.copyWith(fullness: 21);

    test('a save schedules the next need', () async {
      final container = start(choice: ReminderChoice.accepted, pet: hungry);

      await pet(container).save();
      await pumpEventQueue();

      expect(notifications.scheduled, [
        (
          message: 'Pip is getting hungry.',
          at: noon.add(const Duration(minutes: 24)),
        ),
      ]);
    });

    test('two saves at once leave one, for the pet as it is now', () async {
      final container = start(choice: ReminderChoice.accepted, pet: hungry);

      pet(container).care(CareAction.snack);
      pet(container).care(CareAction.snack);
      await pumpEventQueue();

      expect(repository.saves, hasLength(2));
      expect(notifications.cancels, 2);
      // 51 to 19 is 32 drops of 12 minutes.
      expect(notifications.scheduled, [
        (
          message: 'Pip is getting hungry.',
          at: noon.add(const Duration(minutes: 32 * 12)),
        ),
      ]);
    });

    for (final choice in [ReminderChoice.notAsked, ReminderChoice.declined]) {
      test('nothing is scheduled when ${choice.name}', () async {
        final container = start(choice: choice, pet: hungry);

        await pet(container).save();
        await pumpEventQueue();

        expect(notifications.scheduled, isEmpty);
        expect(repository.saves.single.reminders, choice);
      });
    }

    test('a reminder that can\'t be made doesn\'t cost the save', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        pet: hungry,
        text: (_, _) => throw StateError('no text'),
      );

      final errors = <Object>[];
      await runZonedGuarded(() async {
        pet(container).care(CareAction.snack);
        await pumpEventQueue();
      }, (error, _) => errors.add(error));

      expect(repository.saves.single.pet.fullness, 36);
      expect(errors.single, isStateError);
    });

    test('at ×60 it comes 60 times as soon', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        pet: hungry,
        flavor: 'development',
      );

      container.read(debugToolsProvider)
        ..jump(const Duration(minutes: 4))
        ..setSpeed(60);
      await pumpEventQueue();

      // 20 of the 24 minutes are left.
      expect(
        notifications.scheduled.last.at,
        noon.add(const Duration(seconds: 20)),
      );
    });

    test('one already due when it would be set is skipped', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        pet: hungry,
        flavor: 'development',
      );

      container.read(debugToolsProvider).setSpeed(1440);
      // The 24 minutes to the reminder take one real second.
      device.advance(const Duration(seconds: 1));
      await pumpEventQueue();

      expect(notifications.cancels, 1);
      expect(notifications.scheduled, isEmpty);
    });

    test('after a debug jump it comes at the device\'s time', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        pet: hungry,
        flavor: 'development',
      );

      container.read(debugToolsProvider).jump(const Duration(minutes: 10));
      await pumpEventQueue();

      expect(
        notifications.scheduled.single.at,
        noon.add(const Duration(minutes: 14)),
      );
    });
  });

  group('at the end of a generation', () {
    /// An Elder an hour before it retires.
    final elder = raisedPet.copyWith(
      stage: LifeStage.elder,
      seenStage: LifeStage.elder,
      line: Line.gentle,
      form: AdultForm.lumen,
      hatchedAt: noon.subtract(const Duration(days: 27, hours: 23)),
    );

    test('a need that would drop after retiring gets no reminder', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        // Below 20 after 132 minutes.
        pet: elder.copyWith(fullness: 30),
      );

      await pet(container).save();
      await pumpEventQueue();

      expect(notifications.scheduled, isEmpty);
    });

    test('the new pet\'s reminder replaces the old one\'s', () async {
      final container = start(
        choice: ReminderChoice.accepted,
        pet: elder.copyWith(fullness: 21),
      );
      await pet(container).save();
      await pumpEventQueue();
      expect(notifications.scheduled, hasLength(1));

      device.advance(const Duration(hours: 1));
      await pet(container).save();
      await pumpEventQueue();
      expect(container.read(petProvider).retired, isTrue);
      expect(notifications.scheduled, isEmpty);

      container.read(goodbyeProvider.notifier).close();
      await pumpEventQueue();
      expect(container.read(petProvider).isEgg, isTrue);
      // Not before the egg has hatched.
      expect(
        notifications.scheduled.single.at.isAfter(
          device.now.add(const Duration(minutes: 10)),
        ),
        isTrue,
      );
    });
  });

  group('the offer', () {
    bool offered(ProviderContainer container) =>
        container.read(reminderOfferProvider);

    void comeBack(ProviderContainer container, Duration away) {
      pet(container).pause();
      device.advance(away);
      container.read(awayNoteProvider.notifier).resume();
    }

    test('isn\'t made on first launch or after a short absence', () {
      final container = start();
      expect(offered(container), isFalse);

      comeBack(container, const Duration(minutes: 10));
      expect(offered(container), isFalse);
      expect(notifications.permissionRequests, 0);
    });

    test('is made once the first away note is closed', () {
      final container = start();
      comeBack(container, const Duration(hours: 2));
      expect(offered(container), isFalse);

      container.read(awayNoteProvider.notifier).dismiss();

      expect(offered(container), isTrue);
      expect(notifications.permissionRequests, 0);
    });

    test('is made after a start from an older save', () {
      final container = start(
        choice: ReminderChoice.notAsked,
        ago: const Duration(hours: 2),
      );
      container.read(awayNoteProvider.notifier).dismiss();

      expect(offered(container), isTrue);
    });

    test('a yes asks for permission, is saved and schedules', () async {
      final container = start();
      comeBack(container, const Duration(hours: 2));
      container.read(awayNoteProvider.notifier).dismiss();

      await container.read(reminderOfferProvider.notifier).accept();
      await pumpEventQueue();

      expect(offered(container), isFalse);
      expect(notifications.permissionRequests, 1);
      expect(repository.saves.last.reminders, ReminderChoice.accepted);
      expect(notifications.scheduled, hasLength(1));
    });

    test('a no is saved, asks for nothing and isn\'t repeated', () async {
      final container = start();
      comeBack(container, const Duration(hours: 2));
      container.read(awayNoteProvider.notifier).dismiss();

      await container.read(reminderOfferProvider.notifier).decline();
      expect(offered(container), isFalse);
      expect(repository.saves.last.reminders, ReminderChoice.declined);

      comeBack(container, const Duration(hours: 2));
      container.read(awayNoteProvider.notifier).dismiss();
      expect(offered(container), isFalse);
      expect(notifications.permissionRequests, 0);
      expect(notifications.scheduled, isEmpty);
    });

    test('a new egg keeps the answer', () async {
      final container = start(
        choice: ReminderChoice.declined,
        flavor: 'development',
      );

      container.read(debugToolsProvider).reset();

      expect(repository.saves.last.reminders, ReminderChoice.declined);
    });
  });
}
