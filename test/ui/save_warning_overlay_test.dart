import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/minigame_session.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/state/reminder_offer.dart';
import 'package:starling/state/save_warning.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';
import 'package:starling/ui/save_warning_overlay.dart';

import '../domain/raised_pet.dart';
import 'pixel/fits.dart';

class _Warned extends SaveWarning {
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

class _FixedOffer extends ReminderOffer {
  _FixedOffer(this._offered);

  final bool _offered;

  @override
  bool build() => _offered;
}

void main() {
  Future<void> pumpWarning(
    WidgetTester tester, {
    PetState? pet,
    AwaySummary? note,
    bool offered = false,
    Locale locale = const Locale('en'),
  }) => tester.pumpWidget(
    ProviderScope(
      overrides: [
        petProvider.overrideWith(() => _FixedPet(pet ?? raisedPet)),
        awayNoteProvider.overrideWith(() => _FixedNote(note)),
        reminderOfferProvider.overrideWith(() => _FixedOffer(offered)),
        saveWarningProvider.overrideWith(_Warned.new),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const SaveWarningOverlay(),
      ),
    ),
  );

  testWidgets('waits for the evolution moment', (tester) async {
    await pumpWarning(tester, pet: raisedPet.copyWith(stage: LifeStage.adult));

    expect(find.byType(PixelPanel), findsNothing);
  });

  testWidgets('waits for the away note', (tester) async {
    await pumpWarning(
      tester,
      note: AwaySummary(
        away: const Duration(hours: 2),
        simulated: const Duration(hours: 2),
        before: raisedPet,
        after: raisedPet,
        slept: false,
        gotSick: false,
      ),
    );

    expect(find.byType(PixelPanel), findsNothing);
  });

  testWidgets('waits for the reminder offer', (tester) async {
    await pumpWarning(tester, offered: true);

    expect(find.byType(PixelPanel), findsNothing);
  });

  testWidgets('waits for the player to be done with the minigames', (
    tester,
  ) async {
    await pumpWarning(tester);
    final session = ProviderScope.containerOf(
      tester.element(find.byType(SaveWarningOverlay)),
    ).read(minigameSessionProvider.notifier);

    session.openMenu();
    await tester.pump();
    expect(find.byType(PixelPanel), findsNothing);

    session.close();
    await tester.pump();
    expect(find.byType(PixelPanel), findsOneWidget);
  });

  for (final (language, title) in [
    ('en', "Couldn't save"),
    ('it', 'Salvataggio non riuscito'),
  ]) {
    testWidgets('fits the game in $language', (tester) async {
      await pumpWarning(tester, locale: Locale(language));

      expect(fits(tester, find.text(title)), isTrue);
      expect(fits(tester, find.text('OK')), isTrue);
      expect(
        tester.getSize(find.byType(PixelPanel)).height,
        lessThan(tester.getSize(find.byType(PixelCanvas)).height),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
