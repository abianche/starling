import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/domain/pet_state.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/need_bars_overlay.dart';

import '../state/fake_clock.dart';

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
        overrides: [clockProvider.overrideWithValue(fake.clock), ...overrides],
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

  double fillOf(WidgetTester tester, Need need) => tester
      .widget<FractionallySizedBox>(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is NeedBar && w.need == need),
          matching: find.byType(FractionallySizedBox),
        ),
      )
      .widthFactor!;

  Color fillColorOf(WidgetTester tester, Need need) => tester
      .widget<ColoredBox>(
        find.descendant(
          of: find.byWidgetPredicate((w) => w is NeedBar && w.need == need),
          matching: find.byType(ColoredBox),
        ),
      )
      .color;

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
    final pet = _SetPet(PetState.newEgg().copyWith(fullness: 20, mood: 25));
    await pumpOverlay(tester, overrides: [petProvider.overrideWith(() => pet)]);

    expect(barOf(tester, Need.fullness).isLow, isTrue);
    expect(fillColorOf(tester, Need.fullness), NeedBar.lowFillColor);
    expect(fillOf(tester, Need.fullness), closeTo(0.2, 1e-9));
    expect(
      find.bySemanticsLabel('Fullness: 20 out of 100, low'),
      findsOneWidget,
    );

    expect(barOf(tester, Need.mood).isLow, isFalse);
    expect(fillColorOf(tester, Need.mood), NeedBar.fillColor);
    expect(find.bySemanticsLabel('Mood: 25 out of 100'), findsOneWidget);

    pet.set(pet.state.copyWith(fullness: 60, hygiene: 10));
    await tester.pump();

    expect(fillColorOf(tester, Need.fullness), NeedBar.fillColor);
    expect(fillColorOf(tester, Need.hygiene), NeedBar.lowFillColor);
    expect(
      find.bySemanticsLabel('Hygiene: 10 out of 100, low'),
      findsOneWidget,
    );
  });

  testWidgets('speaks Italian', (tester) async {
    final pet = _SetPet(PetState.newEgg().copyWith(energy: 20));
    await pumpOverlay(
      tester,
      locale: const Locale('it'),
      overrides: [petProvider.overrideWith(() => pet)],
    );

    for (final label in ['Sazietà', 'Energia', 'Umore', 'Igiene']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.bySemanticsLabel('Sazietà: 100 su 100'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Energia: 20 su 100, livello basso'),
      findsOneWidget,
    );
  });
}
