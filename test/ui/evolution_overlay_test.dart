import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/evolution_moment.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/evolution_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../domain/raised_pet.dart';
import 'pixel/fits.dart';

class _FixedPet extends Pet {
  _FixedPet(this._initial);

  final PetState _initial;

  @override
  PetState build() => _initial;

  @override
  void markSeen(LifeStage stage) => state = state.copyWith(seenStage: stage);
}

void main() {
  PetState juvenile(Line line) =>
      raisedPet.copyWith(stage: LifeStage.juvenile, line: line);
  PetState adult(AdultForm form) => raisedPet.copyWith(
    stage: LifeStage.adult,
    line: Line.clever,
    form: form,
  );

  PetState elder(AdultForm form) =>
      adult(form).copyWith(stage: LifeStage.elder);

  Future<ProviderContainer> pump(
    WidgetTester tester,
    PetState pet, {
    Locale locale = const Locale('en'),
    bool announced = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [petProvider.overrideWith(() => _FixedPet(pet))],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const EvolutionOverlay(),
        ),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(EvolutionOverlay)),
    );
    if (announced) {
      container.read(evolutionMomentProvider.notifier).announce();
      await tester.pump();
    }
    return container;
  }

  testWidgets('shows nothing until the animation has played', (tester) async {
    await pump(tester, adult(AdultForm.sage), announced: false);

    expect(find.byType(PixelPanel), findsNothing);
  });

  for (final (pet, locale, title, name) in [
    (adult(AdultForm.sage), 'en', 'Pip is growing up!', 'Sage'),
    (adult(AdultForm.aurora), 'en', 'Pip is growing up!', 'Aurora'),
    (adult(AdultForm.sage), 'it', 'Pip sta crescendo!', 'Saggio'),
    (elder(AdultForm.mope), 'en', 'Pip is an Elder now!', 'Elder · Mope'),
    (
      elder(AdultForm.mope),
      'it',
      "Per Pip inizia l'età d'oro!",
      'Anziano · Musone',
    ),
    (juvenile(Line.swift), 'en', 'Pip is growing up!', 'Juvenile · Swift'),
    (juvenile(Line.swift), 'it', 'Pip sta crescendo!', 'Giovane · Veloce'),
  ]) {
    testWidgets('announces $name in $locale', (tester) async {
      await pump(tester, pet, locale: Locale(locale));

      expect(find.text(title), findsOneWidget);
      expect(find.text(name), findsOneWidget);
    });
  }

  testWidgets('OK closes it and the stage counts as seen', (tester) async {
    final container = await pump(tester, adult(AdultForm.sage));

    await tester.tap(find.text('OK'));
    await tester.pump();

    expect(find.byType(PixelPanel), findsNothing);
    expect(container.read(petProvider).seenStage, LifeStage.adult);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('every name fits on one line in ${locale.languageCode}, below '
        'the pet', (tester) async {
      for (final pet in [
        raisedPet.copyWith(seenStage: LifeStage.hatchling),
        for (final line in Line.values) juvenile(line),
        for (final form in AdultForm.values) ...[adult(form), elder(form)],
      ]) {
        // The widest name a player can give.
        await pump(tester, pet.copyWith(name: 'W' * 12), locale: locale);

        final name = find.descendant(
          of: find.byType(Text).at(1),
          matching: find.byType(RichText),
        );
        expect(fits(tester, name), isTrue, reason: '${pet.line} ${pet.form}');
        final panel = tester.renderObject<RenderBox>(find.byType(PixelPanel));
        final canvas = tester.renderObject<RenderBox>(
          find
              .descendant(
                of: find.byType(PixelCanvas),
                matching: find.byType(DefaultTextStyle),
              )
              .first,
        );
        final top = panel.localToGlobal(Offset.zero, ancestor: canvas);
        // The pet's sprite ends 32 pixels below the middle of the room.
        expect(top.dy, greaterThanOrEqualTo(canvas.size.height / 2 + 32));
        expect(top.dx, moreOrLessEquals(top.dx.roundToDouble()));
        expect(top.dy, moreOrLessEquals(top.dy.roundToDouble()));
      }
    });
  }
}
