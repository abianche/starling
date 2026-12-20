import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'game/starling_game.dart';
import 'l10n/app_localizations.dart';
import 'ui/care_buttons_overlay.dart';
import 'ui/need_bars_overlay.dart';

void main() {
  runApp(const ProviderScope(child: MainApp()));
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  // Kept in state so rebuilds don't restart the game.
  final _game = StarlingGame();
  final _gameWidgetKey =
      GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: RiverpodAwareGameWidget<StarlingGame>(
        key: _gameWidgetKey,
        game: _game,
        overlayBuilderMap: {
          Overlays.needBars: (context, game) => const NeedBarsOverlay(),
          Overlays.careButtons: (context, game) => const CareButtonsOverlay(),
        },
        initialActiveOverlays: const [Overlays.needBars, Overlays.careButtons],
      ),
    );
  }
}
