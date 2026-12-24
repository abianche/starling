import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/flavor.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/debug_panel_overlay.dart';
import 'package:starling/ui/need_bars_overlay.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../data/fake_save_repository.dart';
import '../state/fake_clock.dart';
import 'pixel/fits.dart';
import '../domain/raised_pet.dart';

void main() {
  late FakeSaveRepository repository;

  setUp(() => repository = FakeSaveRepository());

  Future<ProviderContainer> pumpPanel(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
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
          ),
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Stack(children: [NeedBarsOverlay(), DebugPanelOverlay()]),
        ),
      ),
    );
    await tester.longPressAt(tester.getCenter(find.byType(NeedBar).first));
    await tester.pump();
    return ProviderScope.containerOf(
      tester.element(find.byType(DebugPanelOverlay)),
    );
  }

  Finder inPanel(Finder finder) => find.descendant(
    of: find.byType(DebugPanelOverlay),
    matching: finder,
  );

  Future<void> press(WidgetTester tester, String label) async {
    final button = inPanel(find.widgetWithText(PixelButton, label));
    await tester.ensureVisible(button);
    await tester.pump();
    await tester.tap(button);
    await tester.pump();
  }

  bool enabled(WidgetTester tester, String label) => tester
      .widget<PixelButton>(inPanel(find.widgetWithText(PixelButton, label)))
      .enabled;

  testWidgets('the opener covers the need bars, which are left visible', (
    tester,
  ) async {
    await pumpPanel(tester);
    await press(tester, 'Close');

    expect(find.text('Debug'), findsNothing);
    final bars = tester.getRect(find.byType(PixelPanel));
    final opener = tester.getRect(inPanel(find.byType(GestureDetector)));
    expect(opener.expandToInclude(bars), opener);
  });

  testWidgets('sets coins, rest and health, dimming the current one', (
    tester,
  ) async {
    final container = await pumpPanel(tester);
    PetState pet() => container.read(petProvider);

    await press(tester, '0');
    await press(tester, '+10');
    await press(tester, '+1');
    expect(pet().coins, 11);
    expect(find.text('Coins: 11'), findsOneWidget);

    expect(enabled(tester, 'Awake'), isFalse);
    await press(tester, 'Napping');
    expect(pet().rest, Rest.napping);
    await press(tester, 'Awake');
    expect(pet().rest, Rest.awake);

    await press(tester, 'Medicine given');
    expect(pet().sickness.medicine, isTrue);
    expect(enabled(tester, 'Medicine given'), isFalse);
    await press(tester, 'Sick');
    expect(pet().sick, isTrue);
    expect(pet().sickness.medicine, isFalse);
    await press(tester, 'Well');
    expect(pet().sick, isFalse);

    await press(tester, 'New egg');
    expect(pet(), PetState.newEgg(DateTime(2026, 12, 20, 12), seed: 1));
    expect(inPanel(find.byType(PixelBar)), findsNothing);
    expect(find.text('Napping'), findsNothing);
    expect(find.text('Sick'), findsNothing);
    expect(find.text('New egg'), findsOneWidget);
  });

  testWidgets('sets the time speed, dimming the current one', (tester) async {
    final container = await pumpPanel(tester);
    expect(enabled(tester, '×1'), isFalse);

    for (final speed in [60, 1440, 1]) {
      await press(tester, '×$speed');
      expect(container.read(gameTimeProvider).speed, speed);
      for (final other in [1, 60, 1440]) {
        expect(enabled(tester, '×$other'), other != speed);
      }
    }
  });

  testWidgets('a need is set by a tap or a drag, saved once', (tester) async {
    final container = await pumpPanel(tester);
    final bar = inPanel(find.byType(PixelBar)).first;
    await tester.ensureVisible(bar);
    await tester.pump();

    await tester.tapAt(tester.getCenter(bar));
    await tester.pump();
    expect(container.read(petProvider).fullness, 50);
    expect(repository.saves, hasLength(1));

    final rect = tester.getRect(bar);
    final drag = await tester.startGesture(rect.center);
    await drag.moveBy(Offset(-rect.width / 4, 0));
    await drag.moveTo(rect.centerLeft - const Offset(20, 0));
    await tester.pump();
    expect(inPanel(find.text('0')), findsNWidgets(2));
    expect(repository.saves, hasLength(1));
    await drag.up();
    await tester.pump();

    expect(container.read(petProvider).fullness, 0);
    expect(repository.saves, hasLength(2));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('every label fits in ${locale.languageCode}', (tester) async {
      await pumpPanel(tester, locale: locale);

      final panel = tester.getRect(inPanel(find.byType(PixelPanel)));
      final texts = inPanel(find.byType(RichText));
      expect(texts, findsAtLeastNWidgets(25));
      for (var i = 0; i < texts.evaluate().length; i++) {
        expect(fits(tester, texts.at(i)), isTrue);
        final rect = tester.getRect(texts.at(i));
        expect(rect.left, greaterThan(panel.left));
        expect(rect.right, lessThan(panel.right));
      }
    });
  }
}
