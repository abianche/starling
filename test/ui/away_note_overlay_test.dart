import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/catch_up.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/away_note.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/away_note_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../domain/raised_pet.dart';

class _FixedNote extends AwayNote {
  _FixedNote(this._summary);

  final AwaySummary? _summary;

  @override
  AwaySummary? build() => _summary;
}

class _FixedPet extends Pet {
  _FixedPet(this._initial);

  final PetState _initial;

  @override
  PetState build() => _initial;

  void set(PetState pet) => state = pet;
}

void main() {
  final well = raisedPet;
  final sick = well.copyWith(sick: true);
  final medicated = sick.copyWith(
    sickness: const SicknessProgress(medicine: true),
  );

  Future<void> pumpNote(
    WidgetTester tester, {
    PetState? pet,
    bool slept = false,
    Locale locale = const Locale('en'),
  }) => tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        petProvider.overrideWith(() => _FixedPet(pet ?? well)),
        awayNoteProvider.overrideWith(
          () => _FixedNote(
            pet == null
                ? null
                : AwaySummary(
                    away: const Duration(hours: 2),
                    simulated: const Duration(hours: 2),
                    before: well,
                    after: pet,
                    slept: slept,
                    gotSick: pet.sick,
                  ),
          ),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const AwayNoteOverlay(),
      ),
    ),
  );

  /// The note's lines, without its title and button.
  List<String> lines(WidgetTester tester) {
    final texts = [
      for (final text in tester.widgetList<Text>(find.byType(Text))) text.data!,
    ];
    return texts.sublist(1, texts.length - 1);
  }

  testWidgets('shows nothing without a note', (tester) async {
    await pumpNote(tester);

    expect(find.byType(PixelPanel), findsNothing);
    expect(find.byType(Text), findsNothing);
  });

  for (final (name, pet, slept, expected) in [
    ('a well pet', well, false, ["It's doing well."]),
    (
      'a pet that slept',
      well,
      true,
      ['It had a good sleep.', "It's doing well."],
    ),
    (
      'a sleeping pet, without its low needs',
      well.copyWith(rest: Rest.night, fullness: 0),
      true,
      ["It's sleeping soundly."],
    ),
    (
      'a sick pet, before its low needs',
      sick.copyWith(fullness: 0),
      false,
      ["It's feeling poorly. Some medicine will help."],
    ),
    (
      'a sick pet asleep',
      sick.copyWith(rest: Rest.night),
      true,
      [
        "It's sleeping soundly.",
        "It's feeling poorly. Some medicine will help.",
      ],
    ),
    (
      'a sick pet given medicine',
      medicated,
      false,
      ['The medicine is helping. Now it needs some rest.'],
    ),
    (
      'a sick pet given medicine, already asleep',
      medicated.copyWith(rest: Rest.night),
      true,
      ["It's sleeping soundly.", 'The medicine is helping.'],
    ),
    (
      'low Fullness',
      well.copyWith(fullness: 24),
      false,
      ["It's getting hungry."],
    ),
    ('low Energy', well.copyWith(energy: 24), false, ['It could use a nap.']),
    ('low Mood', well.copyWith(mood: 24), false, ['It would love a cuddle.']),
    (
      'low Hygiene',
      well.copyWith(hygiene: 24),
      false,
      ["It's ready for a bath."],
    ),
    (
      'only the lowest of several low needs',
      well.copyWith(fullness: 20, mood: 5, hygiene: 10),
      false,
      ['It would love a cuddle.'],
    ),
    (
      'a need at 25, which is not low',
      well.copyWith(fullness: 25),
      false,
      ["It's doing well."],
    ),
  ]) {
    testWidgets('tells about $name', (tester) async {
      await pumpNote(tester, pet: pet, slept: slept);

      expect(find.text('Welcome back!'), findsOneWidget);
      expect(lines(tester), expected);
    });
  }

  testWidgets('waits for the evolution moment', (tester) async {
    await pumpNote(tester, pet: well.copyWith(stage: LifeStage.adult));

    expect(find.byType(PixelPanel), findsNothing);
  });

  testWidgets('a sick pet\'s note never says "you"', (tester) async {
    await pumpNote(tester, pet: sick);

    final text = lines(tester).join(' ').toLowerCase();
    expect(text, contains('medicine'));
    expect(text, isNot(matches(r'\byou')));
  });

  testWidgets('speaks Italian', (tester) async {
    await pumpNote(
      tester,
      pet: sick,
      slept: true,
      locale: const Locale('it'),
    );

    expect(find.text('Che bello rivederti!'), findsOneWidget);
    expect(lines(tester), [
      'Ha fatto una bella dormita.',
      "Non si sente bene. Un po' di medicina aiuterà.",
    ]);
  });

  testWidgets('a note left open follows the pet', (tester) async {
    await pumpNote(tester, pet: well.copyWith(rest: Rest.night));
    expect(lines(tester), ["It's sleeping soundly."]);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(AwayNoteOverlay)),
    );
    (container.read(petProvider.notifier) as _FixedPet).set(
      well.copyWith(fullness: 20),
    );
    await tester.pump();

    expect(lines(tester), ['It had a good sleep.', "It's getting hungry."]);
  });

  testWidgets('OK closes the note', (tester) async {
    await pumpNote(tester, pet: well);

    await tester.tap(find.text('OK'));
    await tester.pump();

    expect(find.byType(PixelPanel), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('the longest note fits in ${locale.languageCode}, centred on '
        'whole pixels', (tester) async {
      await pumpNote(tester, pet: medicated, slept: true, locale: locale);

      for (final text in find.byType(Text).evaluate()) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(
            of: find.byWidget(text.widget),
            matching: find.byType(RichText),
          ),
        );
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph.getMinIntrinsicHeight(paragraph.size.width),
          lessThanOrEqualTo(paragraph.size.height + 1e-6),
        );
      }
      final panel = tester.renderObject<RenderBox>(find.byType(PixelPanel));
      final canvas = tester.renderObject<RenderBox>(
        find
            .descendant(
              of: find.byType(PixelCanvas),
              matching: find.byType(DefaultTextStyle),
            )
            .first,
      );
      final origin = panel.localToGlobal(Offset.zero, ancestor: canvas);
      expect(origin.dx, moreOrLessEquals(origin.dx.roundToDouble()));
      expect(origin.dy, moreOrLessEquals(origin.dy.roundToDouble()));
      expect((Offset.zero & canvas.size).contains(origin), isTrue);
      expect(origin.dy + panel.size.height, lessThan(canvas.size.height));
    });
  }
}
