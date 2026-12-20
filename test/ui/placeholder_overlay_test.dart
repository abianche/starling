import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/state/pet.dart';
import 'package:starling/ui/placeholder_overlay.dart';

import '../state/fake_clock.dart';

void main() {
  late FakeClock fake;

  setUp(() => fake = FakeClock(DateTime(2026, 12, 20, 12)));

  Future<ProviderContainer> pumpOverlay(
    WidgetTester tester,
    Locale locale,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(fake.clock)],
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const PlaceholderOverlay(),
        ),
      ),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(PlaceholderOverlay)),
    );
  }

  testWidgets('Feed raises Fullness', (tester) async {
    final container = await pumpOverlay(tester, const Locale('en'));
    expect(container.read(petProvider).fullness, 100);

    fake.advance(const Duration(minutes: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(petProvider).fullness, 95);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(container.read(petProvider).fullness, 100);
  });

  testWidgets('speaks Italian', (tester) async {
    await pumpOverlay(tester, const Locale('it'));
    expect(find.text('Dai da mangiare'), findsOneWidget);
  });
}
