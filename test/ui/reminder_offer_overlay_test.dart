import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/state/reminder_offer.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';
import 'package:starling/ui/reminder_offer_overlay.dart';

import 'pixel/fits.dart';
import '../domain/raised_pet.dart';

class _Offered extends ReminderOffer {
  @override
  bool build() => true;
}

class _FixedPet extends Pet {
  _FixedPet(this._initial);

  final PetState _initial;

  @override
  PetState build() => _initial;
}

class _FixedNote extends AwayNote {
  _FixedNote(this._summary);

  final AwaySummary? _summary;

  @override
  AwaySummary? build() => _summary;
}

void main() {
  Future<void> pumpOffer(
    WidgetTester tester, {
    AwaySummary? note,
    PetState? pet,
    Locale locale = const Locale('en'),
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        petProvider.overrideWith(() => _FixedPet(pet ?? raisedPet)),
        reminderOfferProvider.overrideWith(_Offered.new),
        awayNoteProvider.overrideWith(() => _FixedNote(note)),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const ReminderOfferOverlay(),
      ),
    ),
  );

  testWidgets('waits for the evolution moment', (tester) async {
    await pumpOffer(tester, pet: raisedPet.copyWith(stage: LifeStage.adult));

    expect(find.byType(PixelPanel), findsNothing);
  });

  testWidgets('waits for the away note to be closed', (tester) async {
    final pet = raisedPet;
    await pumpOffer(
      tester,
      note: AwaySummary(
        away: const Duration(hours: 2),
        simulated: const Duration(hours: 2),
        before: pet,
        after: pet,
        slept: false,
        gotSick: false,
      ),
    );

    expect(find.byType(PixelPanel), findsNothing);
  });

  for (final (language, accept, decline) in [
    ('en', 'Yes, please', 'No, thanks'),
    ('it', 'Sì, grazie', 'No, grazie'),
  ]) {
    testWidgets('fits the game in $language', (tester) async {
      await pumpOffer(tester, locale: Locale(language));

      expect(fits(tester, find.text(accept)), isTrue);
      expect(fits(tester, find.text(decline)), isTrue);
      expect(
        tester.getSize(find.byType(PixelPanel)).height,
        lessThan(tester.getSize(find.byType(PixelCanvas)).height),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
