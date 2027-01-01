import 'dart:async';

import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'data/save.dart';
import 'data/save_repository.dart';
import 'game/starling_game.dart';
import 'l10n/app_localizations.dart';
import 'services/device_motion.dart';
import 'services/local_notifications.dart';
import 'state/away_note.dart';
import 'state/flavor.dart';
import 'state/minigame_session.dart';
import 'state/motion.dart';
import 'state/pet.dart';
import 'state/reminders.dart';
import 'state/save.dart';
import 'ui/away_note_overlay.dart';
import 'ui/care_buttons_overlay.dart';
import 'ui/debug_panel_overlay.dart';
import 'ui/egg_hint_overlay.dart';
import 'ui/evolution_overlay.dart';
import 'ui/goodbye_overlay.dart';
import 'ui/minigame_overlay.dart';
import 'ui/naming_overlay.dart';
import 'ui/need_bars_overlay.dart';
import 'ui/reminder_offer_overlay.dart';
import 'ui/reminder_text.dart';
import 'ui/save_warning_overlay.dart';
import 'ui/system_bars.dart';
import 'ui/unreadable_save_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicense);
  final repository = await FileSaveRepository.open();
  final loaded = await repository.load();
  runApp(
    ProviderScope(
      overrides: [
        saveRepositoryProvider.overrideWithValue(repository),
        loadedSaveProvider.overrideWithValue(loaded),
        notificationsProvider.overrideWithValue(LocalNotifications()),
        motionProvider.overrideWithValue(DeviceMotion()),
        reminderTextProvider.overrideWithValue(reminderText),
      ],
      child: const MainApp(),
    ),
  );
}

/// The pixel font's OFL, which must ship with the font.
Stream<LicenseEntry> _fontLicense() async* {
  yield LicenseEntryWithLineBreaks(const [
    'Pixelify Sans',
  ], await rootBundle.loadString('assets/fonts/OFL.txt'));
}

/// The app: the game, or the unreadable save screen when the save couldn't be
/// read.
class MainApp extends ConsumerWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SystemBars(
        child: switch (ref.read(loadedSaveProvider)) {
          Unreadable() => const UnreadableSaveScreen(),
          NoSave() || Loaded() => const _Game(),
        },
      ),
    );
  }
}

/// The Flame game with its overlays. Stops the pet's ticks and pauses a running
/// minigame when the app is hidden, saves the pet when the app goes to the
/// background and catches it up when the app is shown again.
class _Game extends ConsumerStatefulWidget {
  const _Game();

  @override
  ConsumerState<_Game> createState() => _GameState();
}

class _GameState extends ConsumerState<_Game> {
  // Kept in state so rebuilds don't restart the game.
  final _game = StarlingGame();
  final _gameWidgetKey =
      GlobalKey<RiverpodAwareGameWidgetState<StarlingGame>>();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(petProvider.notifier).pause();
        ref.read(minigameSessionProvider.notifier).pause();
      },
      // Always comes before `resumed`; also covers a window shown again
      // without focus.
      onShow: () => ref.read(awayNoteProvider.notifier).resume(),
      onPause: () => unawaited(ref.read(petProvider.notifier).save()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final debugTools = ref.watch(debugToolsEnabledProvider);
    return MinigameBackScope(
      child: RiverpodAwareGameWidget<StarlingGame>(
        key: _gameWidgetKey,
        game: _game,
        overlayBuilderMap: {
          Overlays.needBars: (context, game) => const NeedBarsOverlay(),
          Overlays.careButtons: (context, game) => const CareButtonsOverlay(),
          Overlays.eggHint: (context, game) => const EggHintOverlay(),
          if (debugTools)
            Overlays.debugPanel: (context, game) => const DebugPanelOverlay(),
          Overlays.minigame: (context, game) => const MinigameOverlay(),
          Overlays.saveWarning: (context, game) => const SaveWarningOverlay(),
          Overlays.reminderOffer: (context, game) =>
              const ReminderOfferOverlay(),
          Overlays.awayNote: (context, game) => const AwayNoteOverlay(),
          Overlays.goodbye: (context, game) => const GoodbyeOverlay(),
          Overlays.evolution: (context, game) => const EvolutionOverlay(),
          Overlays.naming: (context, game) => const NamingOverlay(),
        },
        initialActiveOverlays: [
          Overlays.needBars,
          Overlays.careButtons,
          Overlays.eggHint,
          if (debugTools) Overlays.debugPanel,
          Overlays.minigame,
          Overlays.saveWarning,
          Overlays.reminderOffer,
          // Last, so they show over the debug panel after a jump.
          Overlays.awayNote,
          Overlays.goodbye,
          Overlays.evolution,
          Overlays.naming,
        ],
      ),
    );
  }
}
