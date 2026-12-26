import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/minigame.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/game/minigames/minigame_component.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/minigame_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../domain/raised_pet.dart';
import '../game/minigames/fake_minigame.dart';
import 'pixel/fits.dart';

class _FixedPet extends Pet {
  _FixedPet(this._initial);

  final PetState _initial;

  @override
  PetState build() => _initial;
}

class _FixedSession extends MinigameSessionNotifier {
  _FixedSession(this._initial);

  final MinigameSession _initial;

  @override
  MinigameSession? build() => _initial;
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    MinigameSession session, {
    PetState? pet,
    Set<Minigame> playable = const {},
    Locale locale = const Locale('en'),
  }) => tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        petProvider.overrideWith(() => _FixedPet(pet ?? raisedPet)),
        minigameSessionProvider.overrideWith(() => _FixedSession(session)),
        minigamesProvider.overrideWithValue({
          for (final game in playable) game: FakeMinigame.new,
        }),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const MinigameOverlay(),
      ),
    ),
  );

  bool enabled(WidgetTester tester, String label) => tester
      .widget<PixelButton>(
        find.ancestor(of: find.text(label), matching: find.byType(PixelButton)),
      )
      .enabled;

  testWidgets('a Hatchling sees from which stage each game unlocks', (
    tester,
  ) async {
    await pump(
      tester,
      const MinigameMenu(),
      pet: raisedPet.copyWith(
        stage: LifeStage.hatchling,
        seenStage: LifeStage.hatchling,
      ),
      playable: {Minigame.catchFruit},
    );

    expect(find.text('From Fledgling'), findsNWidgets(3));
    for (final game in ['Catch', 'Memory Song', 'Tug of War']) {
      expect(enabled(tester, game), isFalse, reason: game);
    }
  });

  testWidgets('a game that is not in the app yet is coming soon', (
    tester,
  ) async {
    await pump(tester, const MinigameMenu(), playable: {Minigame.catchFruit});

    expect(enabled(tester, 'Catch'), isTrue);
    expect(enabled(tester, 'Memory Song'), isFalse);
    expect(find.text('Coming soon'), findsNWidgets(2));
  });

  testWidgets('Close goes back to the room', (tester) async {
    await pump(tester, const MinigameMenu());

    await tester.tap(find.text('Close'));
    await tester.pump();

    expect(find.byType(PixelPanel), findsNothing);
  });

  for (final (refusal, en, it) in [
    (
      MinigameRefusal.sick,
      'Pip is feeling poorly. Rest comes first.',
      "Pip non sta bene. Prima un po' di riposo.",
    ),
    (
      MinigameRefusal.lowEnergy,
      'Pip is a bit tired. Some rest first?',
      "Pip ha poca energia. Prima un po' di riposo?",
    ),
    (
      MinigameRefusal.lowMood,
      "Pip isn't in the mood. A cuddle first?",
      'Pip non ha voglia di giocare. Prima una coccola?',
    ),
  ]) {
    testWidgets('explains gently a refusal for ${refusal.name}', (
      tester,
    ) async {
      await pump(tester, MinigameMenu(refusal: refusal));
      expect(find.text(en), findsOneWidget);

      await pump(
        tester,
        MinigameMenu(refusal: refusal),
        locale: const Locale('it'),
      );
      expect(find.text(it), findsOneWidget);
    });
  }

  for (final (game, en, it) in [
    (Minigame.catchFruit, 'Agility +5', 'Agilità +5'),
    (Minigame.memorySong, 'Smarts +5', 'Ingegno +5'),
    (Minigame.tugOfWar, 'Strength +5', 'Forza +5'),
  ]) {
    testWidgets('results of ${game.name} show score, growth and coins', (
      tester,
    ) async {
      final results = MinigameResults(
        game: game,
        score: 0.8,
        growth: 5,
        coins: 17,
      );
      await pump(tester, results);
      for (final text in ['Score 80%', en, '+17 coins']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      await pump(tester, results, locale: const Locale('it'));
      for (final text in ['Punteggio 80%', it, '+17 monete']) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });
  }

  testWidgets('results leave out a stat that did not grow', (tester) async {
    await pump(
      tester,
      const MinigameResults(
        game: Minigame.catchFruit,
        score: 1,
        growth: 0,
        coins: 20,
      ),
    );

    expect(find.textContaining('Agility'), findsNothing);
    expect(find.text('+20 coins'), findsOneWidget);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('everything fits in the game in ${locale.languageCode}, on a '
        'small screen too', (tester) async {
      addTearDown(tester.view.reset);
      for (final size in [const Size(320, 568), const Size(411, 914)]) {
        tester.view
          ..devicePixelRatio = 2
          ..physicalSize = size * 2;
        for (final session in [
          for (final refusal in MinigameRefusal.values)
            MinigameMenu(refusal: refusal),
          const MinigamePlaying(Minigame.catchFruit),
          const MinigamePlaying(Minigame.catchFruit, paused: true),
          const MinigameResults(
            game: Minigame.memorySong,
            score: 1,
            growth: 6,
            coins: 20,
          ),
        ]) {
          await pump(
            tester,
            session,
            // The widest name a player can give.
            pet: raisedPet.copyWith(name: 'W' * 12),
            locale: locale,
          );
          expect(tester.takeException(), isNull);
          final game = tester
              .getRect(
                find.descendant(
                  of: find.byType(PixelCanvas),
                  matching: find.byType(FittedBox),
                ),
              )
              .inflate(1e-3);
          for (final button in find.byType(PixelButton).evaluate()) {
            final finder = find.byElementPredicate((e) => e == button);
            final rect = tester.getRect(finder);
            expect(game.contains(rect.topLeft), isTrue);
            expect(game.contains(rect.bottomRight), isTrue);
            expect(
              fits(
                tester,
                find.descendant(of: finder, matching: find.byType(RichText)),
              ),
              isTrue,
            );
          }
        }
      }
    });
  }
}
