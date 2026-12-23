import '../data/fake_save_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/need_bars_overlay.dart';
import 'package:starling/ui/pixel/pixel_theme.dart';
import 'package:starling/ui/pixel/pixel_widgets.dart';

import '../state/fake_clock.dart';
import 'pixel/fits.dart';
import '../domain/raised_pet.dart';

/// A pet that holds whatever state the test sets, with no ticking.
class _SetPet extends Pet {
  _SetPet(this._initial);

  final PetState _initial;

  @override
  PetState build() => _initial;

  void set(PetState pet) => state = pet;
}

void main() {
  late FakeClock fake;

  setUp(() => fake = FakeClock(DateTime(2026, 12, 20, 12)));

  Future<ProviderContainer> pumpOverlay(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    List overrides = const [],
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(fake.clock),
          ...saveOverrides(loaded: loadedPet(raisedPet, fake.now)),
          ...overrides,
        ],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const NeedBarsOverlay(),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(NeedBarsOverlay)),
    );
  }

  NeedBar barOf(WidgetTester tester, Need need) => tester.widget<NeedBar>(
    find.byWidgetPredicate((w) => w is NeedBar && w.need == need),
  );

  PixelBar pixelBarOf(WidgetTester tester, Need need) =>
      tester.widget<PixelBar>(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is NeedBar && w.need == need),
          matching: find.byType(PixelBar),
        ),
      );

  double fillOf(WidgetTester tester, Need need) =>
      pixelBarOf(tester, need).value;

  Color fillColorOf(WidgetTester tester, Need need) =>
      pixelBarOf(tester, need).fillColor;

  testWidgets('shows each need with an icon and a label', (tester) async {
    await pumpOverlay(tester);

    for (final label in ['Fullness', 'Energy', 'Mood', 'Hygiene']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byType(Image), findsNWidgets(4));
    for (final need in Need.values) {
      expect(fillOf(tester, need), 1.0);
    }
  });

  testWidgets('each icon is 16×16 game pixels, next to its bar', (
    tester,
  ) async {
    await pumpOverlay(tester);

    for (final need in Need.values) {
      final row = find.byWidgetPredicate((w) => w is NeedBar && w.need == need);
      final icon = find.descendant(of: row, matching: find.byType(Image));
      final bar = find.descendant(of: row, matching: find.byType(PixelBar));
      expect(tester.getSize(icon), const Size(16, 16));
      expect(
        tester.getCenter(icon).dy,
        closeTo(tester.getCenter(bar).dy, 1e-6),
      );
      expect(tester.getRect(icon).right, lessThan(tester.getRect(bar).left));
    }
  });

  testWidgets('labels use the pixel font on a panel', (tester) async {
    await pumpOverlay(tester);

    expect(
      find.ancestor(
        of: find.byType(NeedBar).first,
        matching: find.byType(PixelPanel),
      ),
      findsOneWidget,
    );
    final style = styleOf(tester, find.text('Fullness'));
    expect(style.fontFamily, PixelText.fontFamily);
    expect(style.color, PixelPalette.ink);
  });

  testWidgets('bars follow the pet provider as time passes', (tester) async {
    await pumpOverlay(tester);

    fake.advance(const Duration(minutes: 60));
    await tester.pump(const Duration(seconds: 1));

    // An hour awake: Fullness -5, Energy -4, Mood -6, Hygiene -3.
    expect(barOf(tester, Need.fullness).value, 95);
    expect(barOf(tester, Need.energy).value, 96);
    expect(barOf(tester, Need.mood).value, 94);
    expect(barOf(tester, Need.hygiene).value, 97);
    expect(fillOf(tester, Need.fullness), closeTo(0.95, 1e-9));
    expect(
      find.bySemanticsLabel('Fullness: 95 out of 100'),
      findsOneWidget,
    );
  });

  testWidgets('a need at 20 is highlighted, one at 25 is not', (
    tester,
  ) async {
    final pet = _SetPet(raisedPet.copyWith(fullness: 20, mood: 25));
    await pumpOverlay(tester, overrides: [petProvider.overrideWith(() => pet)]);

    expect(barOf(tester, Need.fullness).isLow, isTrue);
    expect(
      styleOf(tester, find.text('Fullness')).color,
      PixelPalette.lowText,
    );
    expect(fillColorOf(tester, Need.fullness), PixelPalette.barLowFill);
    expect(fillOf(tester, Need.fullness), closeTo(0.2, 1e-9));
    expect(
      find.bySemanticsLabel('Fullness: 20 out of 100, low'),
      findsOneWidget,
    );

    expect(barOf(tester, Need.mood).isLow, isFalse);
    expect(fillColorOf(tester, Need.mood), PixelPalette.barFill);
    expect(find.bySemanticsLabel('Mood: 25 out of 100'), findsOneWidget);

    pet.set(pet.state.copyWith(fullness: 60, hygiene: 10));
    await tester.pump();

    expect(fillColorOf(tester, Need.fullness), PixelPalette.barFill);
    expect(fillColorOf(tester, Need.hygiene), PixelPalette.barLowFill);
    expect(
      find.bySemanticsLabel('Hygiene: 10 out of 100, low'),
      findsOneWidget,
    );
  });

  testWidgets('speaks Italian', (tester) async {
    final pet = _SetPet(raisedPet.copyWith(energy: 20));
    await pumpOverlay(
      tester,
      locale: const Locale('it'),
      overrides: [petProvider.overrideWith(() => pet)],
    );

    for (final label in ['Sazietà', 'Energia', 'Umore', 'Igiene']) {
      expect(find.text(label), findsOneWidget);
      expect(fits(tester, find.text(label)), isTrue, reason: label);
    }
    expect(find.bySemanticsLabel('Sazietà: 100 su 100'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Energia: 20 su 100, livello basso'),
      findsOneWidget,
    );
  });
}
