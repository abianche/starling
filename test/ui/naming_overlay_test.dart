import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/growth.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/egg_hint_overlay.dart';
import 'package:starling/ui/naming_overlay.dart';
import 'package:starling/ui/pixel/pixel_canvas.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../data/fake_save_repository.dart';
import '../state/fake_clock.dart';
import 'pixel/fits.dart';

void main() {
  final now = DateTime(2026, 12, 20, 12);
  final egg = PetState.newEgg(now, seed: 1);
  final hatched = Growth.hatch(egg, now);

  Future<ProviderContainer> pumpOverlays(
    WidgetTester tester,
    PetState pet, {
    Locale locale = const Locale('en'),
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(now).clock),
          ...saveOverrides(loaded: loadedPet(pet, now)),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Stack(children: [EggHintOverlay(), NamingOverlay()]),
        ),
      ),
    );
    await tester.pump();
    return ProviderScope.containerOf(
      tester.element(find.byType(NamingOverlay)),
    );
  }

  bool okEnabled(WidgetTester tester) =>
      tester.widget<PixelButton>(find.byType(PixelButton)).enabled;

  testWidgets('shows only for a hatched pet without a name', (tester) async {
    await pumpOverlays(tester, egg);

    expect(find.byType(PixelTextField), findsNothing);
    expect(find.byType(PixelButton), findsNothing);
  });

  testWidgets('OK works only with a valid name, then the panel goes', (
    tester,
  ) async {
    final container = await pumpOverlays(tester, hatched);
    expect(okEnabled(tester), isFalse);

    await tester.enterText(find.byType(EditableText), '   ');
    await tester.pump();
    expect(okEnabled(tester), isFalse);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(container.read(petProvider).name, isNull);
    expect(find.byType(PixelTextField), findsOneWidget);

    await tester.enterText(find.byType(EditableText), ' Pip ');
    await tester.pump();
    expect(okEnabled(tester), isTrue);
    await tester.tap(find.text('OK'));
    await tester.pump();

    expect(container.read(petProvider).name, 'Pip');
    expect(find.byType(PixelTextField), findsNothing);
  });

  testWidgets('takes the focus, stops at 12 characters and confirms with the '
      'keyboard', (tester) async {
    final container = await pumpOverlays(tester, hatched);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.focusNode.hasFocus, isTrue);

    await tester.enterText(find.byType(EditableText), 'abcdefghijklmn');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(container.read(petProvider).name, 'abcdefghijkl');
  });

  testWidgets('stays above the keyboard', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2400)
      ..devicePixelRatio = 3
      ..viewInsets = const FakeViewPadding(bottom: 1000);
    addTearDown(tester.view.reset);
    await pumpOverlays(tester, hatched);

    expect(
      tester.getBottomLeft(find.byType(PixelPanel)).dy,
      lessThanOrEqualTo((2400 - 1000) / 3),
    );
    expect(tester.takeException(), isNull);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits the game in ${locale.languageCode}', (tester) async {
      final l10n = lookupAppLocalizations(locale);
      await pumpOverlays(tester, egg, locale: locale);
      final hint = find.text(l10n.eggHint);
      expect(fits(tester, hint), isTrue);
      expect(
        tester.getSize(find.byType(PixelPanel)).width,
        lessThan(tester.getSize(find.byType(PixelCanvas)).width),
      );

      await tester.pumpWidget(const SizedBox());
      await pumpOverlays(tester, hatched, locale: locale);
      expect(find.text(l10n.namingTitle), findsOneWidget);
      expect(fits(tester, find.text(l10n.namingConfirm)), isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
