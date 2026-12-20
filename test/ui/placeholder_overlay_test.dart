import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/state/clock.dart';
import 'package:starling/ui/placeholder_overlay.dart';

import '../state/fake_clock.dart';

void main() {
  late FakeClock fake;

  setUp(() => fake = FakeClock(DateTime(2026, 12, 20, 12)));

  Future<void> pumpOverlay(WidgetTester tester, Locale locale) =>
      tester.pumpWidget(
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

  testWidgets('shows Fullness falling and Feed raising it', (tester) async {
    await pumpOverlay(tester, const Locale('en'));
    expect(find.text('Fullness 100'), findsOneWidget);

    fake.advance(const Duration(minutes: 60));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Fullness 95'), findsOneWidget);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(find.text('Fullness 100'), findsOneWidget);
  });

  testWidgets('speaks Italian', (tester) async {
    await pumpOverlay(tester, const Locale('it'));
    expect(find.text('Sazietà 100'), findsOneWidget);
    expect(find.text('Dai da mangiare'), findsOneWidget);
  });
}
