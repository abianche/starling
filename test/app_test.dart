import 'dart:io';

import 'package:flame/extensions.dart';
import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:starling/data/save.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/minigames.dart';
import 'package:starling/game/room/pet_component.dart';
import 'package:starling/game/room/pet_form.dart';
import 'package:starling/game/room/pet_look.dart';
import 'package:starling/game/room/pet_sprites.dart';
import 'package:starling/game/scene_router.dart';
import 'package:starling/game/starling_game.dart';
import 'package:starling/main.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/flavor.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/care_buttons_overlay.dart';
import 'package:starling/ui/need_bars_overlay.dart';
import 'package:starling/ui/system_bars.dart';
import 'package:starling/ui/unreadable_save_screen.dart';

import 'data/fake_save_repository.dart';
import 'game/minigames/fake_minigame.dart';
import 'services/fake_notifications.dart';
import 'state/fake_clock.dart';
import 'domain/raised_pet.dart';

void main() {
  late FakeClock fake;
  late FakeSaveRepository repository;
  late FakeNotifications notifications;

  setUp(() {
    fake = FakeClock(DateTime(2026, 12, 20, 12));
    repository = FakeSaveRepository();
  });

  Future<StarlingGame> pumpApp(
    WidgetTester tester, {
    LoadResult? loaded,
    String flavor = 'production',
  }) async {
    notifications = FakeNotifications();
    late StarlingGame game;
    // Flame loads on real async work, so run it outside the fake clock.
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            flavorProvider.overrideWithValue(flavor),
            deviceClockProvider.overrideWithValue(fake.clock),
            ...saveOverrides(
              repository: repository,
              loaded: loaded ?? loadedPet(raisedPet, fake.now),
            ),
            ...reminderOverrides(notifications),
            minigamesProvider.overrideWithValue({
              Minigame.catchFruit: FakeMinigame.new,
            }),
          ],
          child: const MainApp(),
        ),
      );
      await tester.pump();
      game = tester
          .widget<RiverpodAwareGameWidget<StarlingGame>>(
            find.byType(RiverpodAwareGameWidget<StarlingGame>),
          )
          .game!;
      await game.ready();
      // Lets the pet's provider subscription register.
      await tester.pump();
    });
    return game;
  }

  PetComponent petOf(StarlingGame game) =>
      game.descendants().whereType<PetComponent>().single;

  Offset petOnScreen(StarlingGame game) =>
      game.camera.localToGlobal(petOf(game).absoluteCenter).toOffset();

  testWidgets('shows the game with the need bars and care buttons overlays', (
    tester,
  ) async {
    final game = await pumpApp(tester);

    expect(game.overlays.isActive(Overlays.needBars), isTrue);
    expect(find.byType(NeedBarsOverlay), findsOneWidget);
    expect(game.overlays.isActive(Overlays.careButtons), isTrue);
    expect(find.byType(CareButtonsOverlay), findsOneWidget);
  });

  testWidgets('time passing reaches the overlay and the pet', (tester) async {
    final game = await pumpApp(tester);
    expect(petOf(game).current, PetLook.happy);

    fake.advance(const Duration(minutes: 60));
    game.ref.read(petProvider.notifier).tick();
    await tester.pump();

    expect(find.bySemanticsLabel('Fullness: 95 out of 100'), findsOneWidget);

    // 22:00, bedtime.
    fake.advance(const Duration(hours: 9));
    game.ref.read(petProvider.notifier).tick();
    await tester.pump();

    expect(petOf(game).current, PetLook.asleep);
  });

  testWidgets('a goodbye to the Elder puts its egg in the room', (
    tester,
  ) async {
    final elder = raisedPet.copyWith(
      stage: LifeStage.elder,
      seenStage: LifeStage.elder,
      line: Line.clever,
      form: AdultForm.sage,
      hatchedAt: fake.now.subtract(const Duration(days: 28)),
    );
    final game = await pumpApp(
      tester,
      loaded: loadedPet(elder, fake.now.subtract(const Duration(days: 3))),
    );
    expect(petOf(game).current, PetLook.happy);

    // The panel takes the taps meant for the pet.
    await tester.tapAt(petOnScreen(game));
    await tester.pump(const Duration(milliseconds: 100));
    expect(game.ref.read(petProvider).bond, elder.bond);

    // The egg's pictures are drawn in real async work. Left unfinished, they
    // would block every later test, as the image cache is shared.
    await tester.runAsync(() async {
      await tester.tap(find.text('Safe travels!'));
      await tester.pump();
      final egg = game.ref.read(petProvider);
      await petAnimations(game.images, egg.genome, petForm(egg, egg.stage));
    });
    await tester.pump();

    expect(petOf(game).current, PetLook.egg);
    expect(find.text('Safe travels!'), findsNothing);
    expect(repository.saves.last.pet.name, 'Pip');
    expect(repository.saves.last.pet.isEgg, isTrue);
  });

  testWidgets('a Meal tap in the overlay feeds the pet', (tester) async {
    final game = await pumpApp(tester);
    fake.advance(const Duration(minutes: 60));

    await tester.tap(find.text('Meal'));
    await tester.pump();

    expect(game.ref.read(petProvider).fullness, 100);
    expect(find.bySemanticsLabel('Fullness: 100 out of 100'), findsOneWidget);
  });

  testWidgets('a tap on the pet reaches it through the overlays', (
    tester,
  ) async {
    final game = await pumpApp(tester);

    await tester.tapAt(petOnScreen(game));
    // Lets Flame's tap recogniser finish its countdown.
    await tester.pump(const Duration(milliseconds: 100));

    expect(game.ref.read(petProvider).bond, 1);
  });

  testWidgets('going to the background saves the pet', (tester) async {
    final game = await pumpApp(tester);
    fake.advance(const Duration(minutes: 5));

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }

    expect(
      repository.saves.single,
      Save(
        pet: game.ref.read(petProvider),
        lastSeen: fake.now,
        reminders: ReminderChoice.notAsked,
      ),
    );
  });

  group('a new game', () {
    testWidgets('shows only the egg and its hint, until it hatches and is '
        'named', (tester) async {
      final game = await pumpApp(tester, loaded: const NoSave());
      expect(petOf(game).current, PetLook.egg);
      expect(find.text('Tap the egg to keep it warm'), findsOneWidget);
      expect(find.byType(NeedBar), findsNothing);
      expect(find.text('Meal'), findsNothing);

      fake.advance(const Duration(minutes: 10));
      game.ref.read(petProvider.notifier).tick();
      await tester.pump();
      expect(petOf(game).current, PetLook.happy);
      expect(find.text('Tap the egg to keep it warm'), findsNothing);
      expect(find.text("It hatched! What's its name?"), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'Pip');
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(find.text("It hatched! What's its name?"), findsNothing);
      expect(find.text('Meal'), findsOneWidget);
      expect(repository.saves.last.pet.name, 'Pip');
    });

    testWidgets('that hatched while away asks the name, then shows the away '
        'note', (tester) async {
      await pumpApp(
        tester,
        loaded: loadedPet(
          PetState.newEgg(fake.now.subtract(const Duration(hours: 2)), seed: 1),
          fake.now.subtract(const Duration(hours: 2)),
        ),
      );
      expect(find.text("It hatched! What's its name?"), findsOneWidget);
      expect(find.text('Welcome back!'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'Pip');
      await tester.pump();
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(find.text('Welcome back!'), findsOneWidget);
    });

    testWidgets('has the debug button with an egg', (tester) async {
      final game = await pumpApp(tester, loaded: const NoSave());
      expect(game.ref.read(petProvider).isEgg, isTrue);

      await tester.tap(find.text('Debug'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Time speed'), findsOneWidget);
    });
  });

  group('away note', () {
    void send(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    Future<void> leaveFor(WidgetTester tester, Duration away) async {
      send(tester, [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      fake.advance(away);
      // A background tick would use up the time away.
      await tester.pump(petTickInterval);
      send(tester, [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await tester.pump();
    }

    testWidgets('resuming after 10 minutes catches up without a note', (
      tester,
    ) async {
      final game = await pumpApp(tester);

      await leaveFor(tester, const Duration(minutes: 10));

      expect(find.text('Welcome back!'), findsNothing);
      expect(game.ref.read(petProvider).mood, 99);
    });

    testWidgets('resuming after 2 hours shows it over the room, and OK goes '
        'back', (tester) async {
      final game = await pumpApp(
        tester,
        loaded: loadedPet(
          raisedPet,
          fake.now,
          reminders: ReminderChoice.declined,
        ),
      );

      await leaveFor(tester, const Duration(hours: 2));
      expect(find.text('Welcome back!'), findsOneWidget);

      // The room takes no taps under the note.
      final fullness = game.ref.read(petProvider).fullness;
      await tester.tap(find.text('Meal'), warnIfMissed: false);
      await tester.tapAt(petOnScreen(game));
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.ref.read(petProvider).fullness, fullness);
      expect(game.ref.read(petProvider).bond, 0);

      await tester.tap(find.text('OK'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Welcome back!'), findsNothing);

      await tester.tap(find.text('Meal'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(game.ref.read(petProvider).fullness, 100);
    });

    for (final (answer, choice, requests) in [
      ('Yes, please', ReminderChoice.accepted, 1),
      ('No, thanks', ReminderChoice.declined, 0),
    ]) {
      testWidgets('closing the first one offers reminders; "$answer" is '
          'remembered', (tester) async {
        await pumpApp(tester);
        await leaveFor(tester, const Duration(hours: 2));
        expect(find.text(answer), findsNothing);

        await tester.tap(find.text('OK'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(notifications.permissionRequests, 0);
        await tester.tap(find.text(answer));
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text(answer), findsNothing);
        expect(notifications.permissionRequests, requests);
        expect(notifications.scheduled, hasLength(requests));
        expect(repository.saves.last.reminders, choice);

        await leaveFor(tester, const Duration(hours: 2));
        await tester.tap(find.text('OK'));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(answer), findsNothing);
      });
    }

    testWidgets('starting from a save 2 hours old shows it', (tester) async {
      await pumpApp(
        tester,
        loaded: Loaded(
          Save(
            pet: raisedPet,
            lastSeen: fake.now.subtract(const Duration(hours: 2)),
            reminders: ReminderChoice.notAsked,
          ),
        ),
      );

      expect(find.text('Welcome back!'), findsOneWidget);
    });
  });

  testWidgets('a failed save tells the player once, and the game goes on', (
    tester,
  ) async {
    final game = await pumpApp(tester);
    repository.full = true;

    await tester.tap(find.text('Meal'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isA<FileSystemException>());
    expect(find.text("Couldn't save"), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Couldn't save"), findsNothing);

    final mood = game.ref.read(petProvider).mood;
    await tester.tap(find.text('Snack'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isA<FileSystemException>());
    expect(find.text("Couldn't save"), findsNothing);
    expect(game.ref.read(petProvider).mood, greaterThanOrEqualTo(mood));

    repository.full = false;
    await tester.tap(find.text('Bath'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(repository.saves.last.pet, game.ref.read(petProvider));
  });

  group('minigames', () {
    final screen = find.byType(RiverpodAwareGameWidget<StarlingGame>);

    /// Taps [label] and gives the game two frames to switch scene.
    Future<void> tap(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
    }

    Future<StarlingGame> startCatch(
      WidgetTester tester, {
      PetState? pet,
    }) async {
      final game = await pumpApp(
        tester,
        loaded: loadedPet(pet ?? raisedPet, fake.now),
      );
      await tap(tester, 'Play');
      await tap(tester, 'Catch');
      return game;
    }

    FakeMinigame minigameOf(StarlingGame game) =>
        game.descendants().whereType<FakeMinigame>().single;

    void send(WidgetTester tester, List<AppLifecycleState> states) =>
        states.forEach(tester.binding.handleAppLifecycleStateChanged);

    const hide = [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ];
    const show = [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ];

    testWidgets('run on their own route, without the room around them', (
      tester,
    ) async {
      final game = await startCatch(tester);

      expect(
        game.router.currentRoute.name,
        Routes.minigame(Minigame.catchFruit),
      );
      expect(minigameOf(game).played, greaterThan(0));
      for (final label in ['Meal', 'Fullness', 'Debug', 'Catch']) {
        expect(find.text(label), findsNothing, reason: label);
      }
      expect(find.text('Leave'), findsOneWidget);
    });

    test("only Memory Song's navigation bar is dark", () {
      for (final game in Minigame.values) {
        final bar = SystemBars.minigame(game);
        expect(bar.statusBarIconBrightness, Brightness.dark);
        expect(
          bar.systemNavigationBarIconBrightness,
          game == Minigame.memorySong ? Brightness.light : Brightness.dark,
          reason: game.name,
        );
      }
    });

    testWidgets('the system bars follow the scene', (tester) async {
      await startCatch(tester);
      expect(
        SystemChrome.latestStyle,
        SystemBars.minigame(Minigame.catchFruit),
      );

      await tap(tester, 'Leave');
      expect(SystemChrome.latestStyle, SystemBars.room);
    });

    testWidgets('finishing twice reports one result and returns to the room', (
      tester,
    ) async {
      final game = await startCatch(tester);

      minigameOf(game)
        ..finish(1)
        ..finish(1);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      final pet = game.ref.read(petProvider);
      expect((pet.agility, pet.coins, pet.energy), (6, 50, 90));
      expect(repository.saves.last.pet, pet);
      expect(game.router.currentRoute.name, Routes.room);
      expect(game.descendants().whereType<FakeMinigame>(), isEmpty);
      expect(find.text('Score 100%'), findsOneWidget);

      await tap(tester, 'OK');
      expect(find.text('Score 100%'), findsNothing);
      expect(find.text('Meal'), findsOneWidget);
    });

    testWidgets('a tired pet refuses and the game does not start', (
      tester,
    ) async {
      final game = await startCatch(
        tester,
        pet: raisedPet.copyWith(energy: 19),
      );

      expect(
        find.text('Pip is a bit tired. Some rest first?'),
        findsOneWidget,
      );
      expect(game.router.currentRoute.name, Routes.room);
      expect(game.descendants().whereType<FakeMinigame>(), isEmpty);
    });

    testWidgets('leaving gives nothing, and the next run starts anew', (
      tester,
    ) async {
      final game = await startCatch(tester);
      final first = minigameOf(game);

      await tap(tester, 'Leave');
      expect(game.router.currentRoute.name, Routes.room);
      expect(game.ref.read(petProvider), raisedPet);

      await tap(tester, 'Play');
      await tap(tester, 'Catch');
      expect(minigameOf(game), isNot(same(first)));
    });

    testWidgets('a score that comes after leaving is ignored', (tester) async {
      final game = await startCatch(tester);
      final minigame = minigameOf(game);
      await tap(tester, 'Leave');
      expect(minigame.isMounted, isFalse);

      minigame.finish(1);
      await tester.pump();

      expect(game.ref.read(petProvider), raisedPet);
      expect(find.text('Score 100%'), findsNothing);
    });

    testWidgets('pause in the background until the player resumes', (
      tester,
    ) async {
      final game = await startCatch(tester);
      final minigame = minigameOf(game);

      send(tester, hide);
      final played = minigame.played;
      send(tester, show);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Paused'), findsOneWidget);
      expect(minigame.played, played);

      await tap(tester, 'Resume');
      expect(find.text('Paused'), findsNothing);
      expect(minigame.played, greaterThan(played));
    });

    testWidgets('can be left while paused, and played again', (tester) async {
      final game = await startCatch(tester);
      send(tester, [...hide, ...show]);
      await tester.pump();

      await tap(tester, 'Leave');
      expect(game.descendants().whereType<FakeMinigame>(), isEmpty);

      await tap(tester, 'Play');
      await tap(tester, 'Catch');
      expect(minigameOf(game).played, greaterThan(0));
    });

    testWidgets('the away note waits until the player is back in the room', (
      tester,
    ) async {
      await startCatch(tester);
      send(tester, hide);
      fake.advance(const Duration(hours: 2));
      send(tester, show);
      await tester.pump();
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text('Welcome back!'), findsNothing);

      await tap(tester, 'Leave');
      expect(find.text('Welcome back!'), findsOneWidget);
    });

    testWidgets("Android's back button goes back to the room", (tester) async {
      final game = await startCatch(tester);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));

      expect(game.router.currentRoute.name, Routes.room);
      expect(screen, findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
    });
  });

  testWidgets('an evolution while away plays, is announced, and only then the '
      'away note shows', (tester) async {
    final game = await pumpApp(
      tester,
      loaded: loadedPet(
        raisedPet.copyWith(
          bond: 50,
          hatchedAt: fake.now.subtract(const Duration(days: 5)),
        ),
        fake.now.subtract(const Duration(days: 2)),
      ),
    );
    expect(find.text('Pip is growing up!'), findsNothing);
    expect(find.text('Welcome back!'), findsNothing);

    // The sprites need real time to be drawn, then the animation game time.
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump(Duration.zero);
    }
    game.update(5);
    await tester.pump();
    expect(find.text('Pip is growing up!'), findsOneWidget);
    expect(find.text('Juvenile · Gentle'), findsOneWidget);
    expect(find.text('Welcome back!'), findsNothing);

    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Pip is growing up!'), findsNothing);
    expect(find.text('Welcome back!'), findsOneWidget);
    expect(repository.saves.last.pet.seenStage, LifeStage.juvenile);
  });

  group('debug panel', () {
    Future<void> press(WidgetTester tester, String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pump();
      await tester.tap(find.text(label));
      await tester.pump(const Duration(milliseconds: 100));
    }

    for (final flavor in ['development', 'production']) {
      testWidgets('its button opens it in $flavor', (tester) async {
        await pumpApp(tester, flavor: flavor);
        expect(find.text('Time speed'), findsNothing);

        await press(tester, 'Debug');

        expect(find.text('Time speed'), findsOneWidget);
      });
    }

    testWidgets('jumping 2 hours shows the away note over it', (tester) async {
      final game = await pumpApp(
        tester,
        flavor: 'development',
        loaded: loadedPet(
          raisedPet,
          fake.now,
          reminders: ReminderChoice.declined,
        ),
      );
      await press(tester, 'Debug');

      await press(tester, '+10 min');
      expect(find.text('Welcome back!'), findsNothing);
      expect(game.ref.read(petProvider).mood, 99);

      await press(tester, '+2 h');
      expect(find.text('Welcome back!'), findsOneWidget);
      expect(game.ref.read(petProvider).mood, 87);

      await press(tester, 'OK');
      expect(find.text('Welcome back!'), findsNothing);
      await press(tester, 'Close');
      expect(find.text('Time speed'), findsNothing);
    });

    testWidgets('setting the pet sick shows the medicine button', (
      tester,
    ) async {
      await pumpApp(tester, flavor: 'development');
      expect(find.text('Medicine · 15 coins'), findsNothing);
      await press(tester, 'Debug');

      await press(tester, 'Sick');
      await press(tester, 'Close');

      expect(find.text('Medicine · 15 coins'), findsOneWidget);
    });
  });

  testWidgets('an unreadable save shows its screen instead of the game', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(
            repository: repository,
            loaded: const Unreadable(FormatException()),
          ),
        ],
        child: const MainApp(),
      ),
    );
    await tester.pump();

    expect(find.byType(UnreadableSaveScreen), findsOneWidget);
    expect(find.text("Can't open the save"), findsOneWidget);
    expect(find.byType(RiverpodAwareGameWidget<StarlingGame>), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(repository.saves, isEmpty);
  });
}
