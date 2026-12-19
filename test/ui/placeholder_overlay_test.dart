import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:starling/l10n/app_localizations.dart';
import 'package:starling/ui/placeholder_overlay.dart';

void main() {
  Future<void> pumpOverlay(WidgetTester tester, Locale locale) =>
      tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PlaceholderOverlay(),
          ),
        ),
      );

  testWidgets('counts each tap on Feed', (tester) async {
    await pumpOverlay(tester, const Locale('en'));
    expect(find.text('Not fed yet'), findsOneWidget);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(find.text('Fed once'), findsOneWidget);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(find.text('Fed 2 times'), findsOneWidget);
  });

  testWidgets('speaks Italian', (tester) async {
    await pumpOverlay(tester, const Locale('it'));
    expect(find.text('Non ancora nutrito'), findsOneWidget);

    await tester.tap(find.text('Dai da mangiare'));
    await tester.pump();
    expect(find.text('Nutrito una volta'), findsOneWidget);
  });
}
