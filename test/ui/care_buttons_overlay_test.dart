import '../data/fake_save_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/care_buttons_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_theme.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../state/fake_clock.dart';
import 'pixel/fits.dart';
import '../domain/raised_pet.dart';

/// A pet that starts from [_initial] instead of a new egg and can be [set] by
/// the test; it still ticks and takes actions like the real one.
class _StartedPet extends Pet {
  _StartedPet(this._initial);

  final PetState _initial;

  @override
  PetState build() {
    super.build();
    return _initial;
  }

  void set(PetState pet) => state = pet;
}

void main() {
  late FakeClock fake;

  setUp(() => fake = FakeClock(DateTime(2026, 12, 20, 12)));

  Future<ProviderContainer> pumpOverlay(
    WidgetTester tester, {
    PetState? pet,
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(loaded: loadedPet(raisedPet, fake.now)),
          if (pet != null) petProvider.overrideWith(() => _StartedPet(pet)),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const CareButtonsOverlay(),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(CareButtonsOverlay)),
    );
  }

  PixelButton button(WidgetTester tester, String label) =>
      tester.widget<PixelButton>(
        find.ancestor(of: find.text(label), matching: find.byType(PixelButton)),
      );

  bool enabled(WidgetTester tester, String label) =>
      button(tester, label).onPressed != null;

  final sick = raisedPet.copyWith(sick: true);

  testWidgets('pressing Meal raises Fullness through the provider', (
    tester,
  ) async {
    final container = await pumpOverlay(tester);
    fake.advance(const Duration(minutes: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(petProvider).fullness, 95);

    await tester.tap(find.text('Meal'));
    await tester.pump();

    expect(container.read(petProvider).fullness, 100);
  });

  testWidgets('Snack and Bath care for the pet', (tester) async {
    final container = await pumpOverlay(
      tester,
      pet: raisedPet.copyWith(fullness: 50, mood: 50, hygiene: 40),
    );

    await tester.tap(find.text('Snack'));
    await tester.pump();
    expect(container.read(petProvider).fullness, 65);
    expect(container.read(petProvider).mood, 53);

    await tester.tap(find.text('Bath'));
    await tester.pump();
    expect(container.read(petProvider).hygiene, 100);
  });

  testWidgets('Nap puts the pet to sleep and Wake up ends the nap', (
    tester,
  ) async {
    final container = await pumpOverlay(
      tester,
      pet: raisedPet.copyWith(energy: 50),
    );
    expect(find.text('Wake up'), findsNothing);

    await tester.tap(find.text('Nap'));
    await tester.pump();
    expect(container.read(petProvider).rest, Rest.napping);
    expect(find.text('Nap'), findsNothing);
    for (final label in ['Meal', 'Snack', 'Bath']) {
      expect(enabled(tester, label), isFalse, reason: label);
    }

    await tester.tap(find.text('Wake up'));
    await tester.pump();
    expect(container.read(petProvider).rest, Rest.awake);
    expect(enabled(tester, 'Meal'), isTrue);
  });

  testWidgets('Nap is disabled at full Energy', (tester) async {
    await pumpOverlay(tester);

    expect(enabled(tester, 'Nap'), isFalse);
    expect(enabled(tester, 'Meal'), isTrue);
  });

  testWidgets('every button is disabled at 23:00', (tester) async {
    final container = await pumpOverlay(
      tester,
      pet: raisedPet.copyWith(energy: 50),
    );
    expect(enabled(tester, 'Meal'), isTrue);
    expect(enabled(tester, 'Nap'), isTrue);

    fake.now = DateTime(2026, 12, 20, 23);
    await tester.pump(const Duration(seconds: 1));

    expect(container.read(petProvider).rest, Rest.night);
    for (final label in ['Meal', 'Snack', 'Bath', 'Nap']) {
      expect(enabled(tester, label), isFalse, reason: label);
    }
    expect(find.text('Wake up'), findsNothing);
  });

  testWidgets('Medicine is hidden while healthy and shown while sick', (
    tester,
  ) async {
    final container = await pumpOverlay(tester, pet: raisedPet);
    final pet = container.read(petProvider.notifier) as _StartedPet;
    expect(find.textContaining('Medicine'), findsNothing);

    pet.set(sick);
    await tester.pump();
    expect(find.text('Medicine · 15 coins'), findsOneWidget);

    pet.set(sick.copyWith(sick: false));
    await tester.pump();
    expect(find.textContaining('Medicine'), findsNothing);
  });

  testWidgets('Medicine is free with too few coins', (tester) async {
    await pumpOverlay(tester, pet: sick.copyWith(coins: 14));

    expect(find.text('Medicine · free'), findsOneWidget);
  });

  testWidgets('Medicine pays, then is disabled for this sickness', (
    tester,
  ) async {
    final container = await pumpOverlay(tester, pet: sick);

    await tester.tap(find.text('Medicine · 15 coins'));
    await tester.pump();

    expect(container.read(petProvider).sickness.medicine, isTrue);
    expect(container.read(petProvider).coins, 15);
    expect(find.text('15'), findsOneWidget);
    expect(enabled(tester, 'Medicine · 15 coins'), isFalse);
  });

  testWidgets('Medicine stays available while asleep', (tester) async {
    await pumpOverlay(tester, pet: sick.copyWith(rest: Rest.napping));

    expect(enabled(tester, 'Medicine · 15 coins'), isTrue);
    expect(enabled(tester, 'Meal'), isFalse);
  });

  testWidgets('Play opens the minigame menu, asleep too', (tester) async {
    final container = await pumpOverlay(
      tester,
      pet: raisedPet.copyWith(rest: Rest.napping),
    );

    await tester.tap(find.text('Play'));
    await tester.pump();

    expect(container.read(minigameSessionProvider), isA<MinigameMenu>());
  });

  testWidgets('Play waits for the evolution moment to end', (tester) async {
    final container = await pumpOverlay(
      tester,
      pet: raisedPet.copyWith(seenStage: LifeStage.hatchling),
    );
    expect(enabled(tester, 'Play'), isFalse);

    container
        .read(evolutionMomentProvider.notifier)
        .dismiss(LifeStage.fledgling);
    await tester.pump();
    expect(enabled(tester, 'Play'), isTrue);
  });

  testWidgets('shows the coin balance', (tester) async {
    await pumpOverlay(tester);

    expect(find.text('30'), findsOneWidget);
    expect(find.bySemanticsLabel('30 coins'), findsOneWidget);
  });

  testWidgets('speaks Italian', (tester) async {
    final container = await pumpOverlay(
      tester,
      pet: sick.copyWith(rest: Rest.napping),
      locale: const Locale('it'),
    );

    for (final label in [
      'Pasto',
      'Spuntino',
      'Bagno',
      'Sveglia',
      'Medicina · 15 monete',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.bySemanticsLabel('30 monete'), findsOneWidget);

    (container.read(petProvider.notifier) as _StartedPet).set(
      sick.copyWith(coins: 0),
    );
    await tester.pump();
    expect(find.text('Pisolino'), findsOneWidget);
    expect(find.text('Medicina · gratis'), findsOneWidget);
  });

  testWidgets('Italian labels fit on one line inside the game', (
    tester,
  ) async {
    final container = await pumpOverlay(
      tester,
      pet: sick.copyWith(rest: Rest.napping),
      locale: const Locale('it'),
    );
    final labels = [
      'Pasto',
      'Spuntino',
      'Bagno',
      'Sveglia',
      'Gioca',
      'Medicina · 15 monete',
    ];
    final game = tester.getRect(
      find.descendant(
        of: find.byType(PixelCanvas),
        matching: find.byType(FittedBox),
      ),
    );

    void expectFits(Iterable<String> labels) {
      for (final label in labels) {
        expect(fits(tester, find.text(label)), isTrue, reason: label);
        final rect = tester.getRect(
          find.ancestor(
            of: find.text(label),
            matching: find.byType(PixelButton),
          ),
        );
        expect(game.contains(rect.topLeft), isTrue, reason: label);
        expect(
          game.contains(rect.bottomRight - const Offset(1e-3, 1e-3)),
          isTrue,
          reason: label,
        );
      }
    }

    expectFits(labels);
    (container.read(petProvider.notifier) as _StartedPet).set(
      sick.copyWith(coins: 0),
    );
    await tester.pump();
    expectFits(['Pisolino', 'Medicina · gratis']);
  });

  testWidgets('buttons and the coin balance use the pixel theme', (
    tester,
  ) async {
    await pumpOverlay(tester);

    expect(find.byType(PixelButton), findsNWidgets(5));
    expect(styleOf(tester, find.text('Meal')).fontFamily, PixelText.fontFamily);
    expect(styleOf(tester, find.text('30')).fontFamily, PixelText.fontFamily);
    expect(
      find.ancestor(of: find.text('30'), matching: find.byType(PixelPanel)),
      findsOneWidget,
    );
    expect(
      tester
          .getSize(
            find
                .ancestor(
                  of: find.text('30'),
                  matching: find.byType(Row),
                )
                .first,
          )
          .height,
      16,
    );
  });
}
