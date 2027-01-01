import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/art/creature.dart';
import 'package:starling/art/egg.dart';
import 'package:starling/art/pixels.dart';
import 'package:starling/domain/genome.dart';
import 'package:starling/domain/seeded_random.dart';
import 'package:starling/game/room/pet_sprites.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/flavor.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/debug_panel_overlay.dart';
import 'package:starling/ui/pet_lab_panel.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../data/fake_save_repository.dart';
import '../domain/raised_pet.dart';
import '../state/fake_clock.dart';
import 'pixel/fits.dart';

void main() {
  late FakeSaveRepository repository;

  setUp(() => repository = FakeSaveRepository());

  Future<void> pressButton(WidgetTester tester, Finder button) async {
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  Finder labelled(String label) => find.widgetWithText(PixelButton, label);

  Finder arrow(String semanticLabel) => find.byWidgetPredicate(
    (w) => w is PixelButton && w.semanticLabel == semanticLabel,
  );

  Future<void> press(WidgetTester tester, String label) =>
      pressButton(tester, labelled(label));

  /// Opens the lab from the debug panel; its random seeds are 10, 20, 30, …
  Future<ProviderContainer> pumpLab(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    int Function()? seeds,
  }) async {
    var seed = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          flavorProvider.overrideWithValue('development'),
          deviceClockProvider.overrideWithValue(
            FakeClock(DateTime(2026, 12, 20, 12)).clock,
          ),
          ...saveOverrides(
            repository: repository,
            loaded: loadedPet(raisedPet, DateTime(2026, 12, 20, 12)),
            eggSeed: seeds ?? () => seed += 10,
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const DebugPanelOverlay(),
        ),
      ),
    );
    await tester.tap(find.text('Debug'));
    await tester.pump();
    final l10n = lookupAppLocalizations(locale);
    await press(tester, l10n.debugOpenPetLab);
    return ProviderScope.containerOf(
      tester.element(find.byType(DebugPanelOverlay)),
    );
  }

  PetLabPreview preview(WidgetTester tester) =>
      tester.widget(find.byType(PetLabPreview));

  bool enabled(WidgetTester tester, Finder button) =>
      tester.widget<PixelButton>(button).enabled;

  testWidgets('a typed seed shows its pet, an invalid one a message', (
    tester,
  ) async {
    await pumpLab(tester);
    expect(find.text('10'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '4294967296');
    await press(tester, 'Show');
    expect(find.text('Use a number, 0–4294967295'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(preview(tester).genome, Genome.fromSeed(10));

    await tester.enterText(find.byType(TextField), '42');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(find.text('Use a number, 0–4294967295'), findsNothing);
    expect(find.text('42'), findsOneWidget);
    expect(preview(tester).genome, Genome.fromSeed(42));
  });

  testWidgets('random changes the seed, back and forward go through them', (
    tester,
  ) async {
    await pumpLab(tester);
    final back = arrow('Previous seed'), forward = arrow('Next seed');
    expect(enabled(tester, back), isFalse);
    expect(enabled(tester, forward), isFalse);

    await press(tester, 'Random');
    expect(find.text('20'), findsOneWidget);
    expect(preview(tester).genome, Genome.fromSeed(20));

    await pressButton(tester, back);
    expect(find.text('10'), findsOneWidget);
    expect(preview(tester).genome, Genome.fromSeed(10));
    expect(enabled(tester, back), isFalse);

    await pressButton(tester, forward);
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('the invalid seed message goes once another seed is shown', (
    tester,
  ) async {
    await pumpLab(tester);
    final message = find.text('Use a number, 0–4294967295');
    for (final leave in [
      () => press(tester, 'Random'),
      () => pressButton(tester, arrow('Previous seed')),
      () => pressButton(tester, arrow('Next seed')),
    ]) {
      await press(tester, 'Show');
      expect(message, findsOneWidget);
      await leave();
      expect(message, findsNothing);
    }
  });

  testWidgets('copies the seed and says so until the seed changes', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await pumpLab(tester);
    await press(tester, 'Copy seed');
    await tester.pump();
    expect(copied, '10');
    expect(labelled('Copied'), findsOneWidget);

    await press(tester, 'Random');
    expect(labelled('Copied'), findsNothing);
    expect(labelled('Copy seed'), findsOneWidget);
  });

  testWidgets('a gene changed by hand no longer matches the seed', (
    tester,
  ) async {
    await pumpLab(tester);
    const note = 'No longer matches its seed';
    final body = Genome.fromSeed(10).body.index;
    expect(find.text(note), findsNothing);

    final next = arrow('Body: next');
    await tester.ensureVisible(next);
    await tester.pump();
    final place = tester.getRect(next);
    await pressButton(tester, next);
    expect(tester.getRect(next), place, reason: 'a second tap must hit it');
    expect(find.text(note), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(
      preview(tester).genome,
      Genome.fromSeed(10).copyWith(
        body: BodyGene.values[(body + 1) % BodyGene.values.length],
      ),
    );

    await pressButton(tester, arrow('Body: previous'));
    expect(find.text(note), findsNothing);
  });

  testWidgets('picks the look and form; the egg has no looks', (tester) async {
    await pumpLab(tester);
    await press(tester, 'Mope');
    await press(tester, 'Sick');
    expect(preview(tester).form, CreatureForm.mope);
    expect(preview(tester).expression, Expression.sick);
    expect(enabled(tester, labelled('Mope')), isFalse);
    expect(enabled(tester, labelled('Sick')), isFalse);

    await press(tester, 'Egg');
    expect(preview(tester).form, isNull);
    for (final look in ['Idle', 'Happy', 'Sad', 'Asleep', 'Sick']) {
      expect(enabled(tester, labelled(look)), isFalse, reason: look);
    }
  });

  testWidgets('shows an adult form grown old, and only those', (tester) async {
    await pumpLab(tester);
    await press(tester, 'Elder');
    expect(preview(tester).elder, isTrue);

    await press(tester, 'Mope');
    expect(preview(tester).elder, isTrue);

    await press(tester, 'Swift');
    expect(preview(tester).elder, isFalse);
    expect(enabled(tester, labelled('Elder')), isFalse);

    await press(tester, 'Sage');
    await press(tester, 'Adult');
    expect(preview(tester).elder, isFalse);
  });

  testWidgets('previews the stages before adult', (tester) async {
    await pumpLab(tester);
    for (final (label, form) in [
      ('Hatchling', CreatureForm.hatchling),
      ('Fledgling', CreatureForm.fledgling),
      ('Swift', CreatureForm.swift),
      ('Clever', CreatureForm.clever),
      ('Sturdy', CreatureForm.sturdy),
      ('Gentle', CreatureForm.gentle),
    ]) {
      await press(tester, label);
      expect(preview(tester).form, form);
    }
  });

  testWidgets('the preview draws the pet shown', (tester) async {
    await pumpLab(tester);

    Future<void> expectPixels(Grid grid) => tester.runAsync(() async {
      final expected = await (await gridImage(grid)).toByteData();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      await tester.pump();
      final image = tester.widget<RawImage>(find.byType(RawImage)).image!;
      final actual = await image.toByteData();
      expect(actual!.buffer.asUint8List(), expected!.buffer.asUint8List());
    });

    // Drawn again inside `runAsync`, as images need real async work.
    await tester.runAsync(() => press(tester, 'Brute'));
    await expectPixels(
      creature(genome: Genome.fromSeed(10), form: CreatureForm.brute),
    );
    await tester.runAsync(() => press(tester, 'Egg'));
    await expectPixels(egg(Genome.fromSeed(10).palette));
  });

  testWidgets('using the lab leaves the pet and its save alone', (
    tester,
  ) async {
    final container = await pumpLab(tester);
    final before = container.read(petProvider);
    final saves = repository.saves.length;

    await press(tester, 'Random');
    await tester.enterText(find.byType(TextField), '42');
    await press(tester, 'Show');
    await pressButton(tester, arrow('Previous seed'));
    await pressButton(tester, arrow('Eyes: next'));
    await press(tester, 'Mope');
    await press(tester, 'Asleep');
    await press(tester, 'Close');

    expect(find.byType(PetLabPanel), findsNothing);
    expect(find.text('Debug'), findsOneWidget);
    expect(container.read(petProvider), before);
    expect(repository.saves, hasLength(saves));
  });

  testWidgets('starts afresh each time it opens', (tester) async {
    await pumpLab(tester);
    await press(tester, 'Random');
    await press(tester, 'Close');
    await press(tester, 'Open the lab');

    expect(find.text('30'), findsOneWidget);
    expect(enabled(tester, arrow('Previous seed')), isFalse);
  });

  testWidgets('the seed field stays above the keyboard', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 1920)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await pumpLab(tester);

    await tester.showKeyboard(find.byType(TextField));
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester.getRect(find.byType(TextField)).bottom,
      lessThanOrEqualTo((1920 - 900) / 3),
    );
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('every label fits in ${locale.languageCode}', (tester) async {
      await pumpLab(
        tester,
        locale: locale,
        seeds: () => SeededRandom.maxSeed,
      );
      final l10n = lookupAppLocalizations(locale);
      await press(tester, l10n.petLabShow);
      await pressButton(tester, arrow(l10n.petLabNextVariant(l10n.geneEyes)));
      expect(find.text(l10n.petLabChanged), findsOneWidget);
      expect(
        find.text(l10n.petLabInvalidSeed(SeededRandom.maxSeed)),
        findsOneWidget,
      );

      final panel = tester.getRect(find.byType(PixelPanel));
      final texts = find.descendant(
        of: find.byType(PetLabPanel),
        matching: find.byType(RichText),
      );
      expect(texts, findsAtLeastNWidgets(45));
      for (var i = 0; i < texts.evaluate().length; i++) {
        expect(fits(tester, texts.at(i)), isTrue);
        final rect = tester.getRect(texts.at(i));
        expect(rect.left, greaterThan(panel.left));
        expect(rect.right, lessThan(panel.right));
      }
    });
  }
}
