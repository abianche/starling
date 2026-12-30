import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/minigame.dart';
import '../domain/pet_state.dart';
import '../game/minigames/minigames.dart';
import '../l10n/app_localizations.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import 'catch_controls.dart';
import 'pixel/message_panel.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_widgets.dart';

/// What the player sees around a minigame: the menu, the button to leave a
/// running game and its controls, the panel over a paused one and the results.
class MinigameOverlay extends ConsumerWidget {
  const MinigameOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(minigameSessionProvider)) {
        null => const SizedBox.shrink(),
        MinigameMenu(:final refusal) => _Menu(refusal: refusal),
        MinigamePlaying(paused: false, :final game) => PixelCanvas(
          child: Stack(
            children: [
              if (game == Minigame.catchFruit) const CatchControls(),
              const _LeaveButton(),
            ],
          ),
        ),
        MinigamePlaying(paused: true) => const _Paused(),
        final MinigameResults results => _Results(results),
      };
}

/// Makes Android's back button go back to the room from the menu, a minigame or
/// its results, instead of leaving the app.
class MinigameBackScope extends ConsumerWidget {
  const MinigameBackScope({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopScope(
    canPop: ref.watch(
      minigameSessionProvider.select((session) => session == null),
    ),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) ref.read(minigameSessionProvider.notifier).close();
    },
    child: child,
  );
}

class _Menu extends ConsumerWidget {
  const _Menu({required this.refusal});

  final MinigameRefusal? refusal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(minigameSessionProvider.notifier);
    final playable = ref.watch(minigamesProvider);
    final (name, locked) = ref.watch(
      petProvider.select(
        (pet) => (
          pet.name!,
          Minigames.refusal(pet) == MinigameRefusal.locked,
        ),
      ),
    );
    final lockedText = l10n.minigameLocked(l10n.stageFledgling);

    return MessagePanel(
      children: [
        Semantics(header: true, child: Text(l10n.minigameMenuTitle)),
        for (final game in Minigame.values)
          if (locked || !playable.containsKey(game))
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PixelButton(onPressed: null, label: _nameOf(l10n, game)),
                Text(locked ? lockedText : l10n.minigameComingSoon),
              ],
            )
          else
            PixelButton(
              onPressed: () => session.start(game),
              label: _nameOf(l10n, game),
            ),
        if (refusal case final refusal?)
          Semantics(
            liveRegion: true,
            child: Text(switch (refusal) {
              MinigameRefusal.locked => lockedText,
              MinigameRefusal.sick => l10n.minigameRefusalSick(name),
              MinigameRefusal.lowEnergy => l10n.minigameRefusalEnergy(name),
              MinigameRefusal.lowMood => l10n.minigameRefusalMood(name),
            }),
          ),
        PixelButton(onPressed: session.close, label: l10n.minigameMenuClose),
      ],
    );
  }

  static String _nameOf(AppLocalizations l10n, Minigame game) => switch (game) {
    Minigame.catchFruit => l10n.minigameCatch,
    Minigame.memorySong => l10n.minigameMemorySong,
    Minigame.tugOfWar => l10n.minigameTugOfWar,
  };
}

class _LeaveButton extends ConsumerWidget {
  const _LeaveButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Align(
    alignment: Alignment.topRight,
    child: Padding(
      padding: const EdgeInsets.all(4),
      child: PixelButton(
        onPressed: ref.read(minigameSessionProvider.notifier).close,
        label: AppLocalizations.of(context).minigameLeave,
      ),
    ),
  );
}

class _Paused extends ConsumerWidget {
  const _Paused();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(minigameSessionProvider.notifier);
    return MessagePanel(
      children: [
        Semantics(header: true, child: Text(l10n.minigamePaused)),
        PixelButton(onPressed: session.resume, label: l10n.minigameResume),
        PixelButton(onPressed: session.close, label: l10n.minigameLeave),
      ],
    );
  }
}

class _Results extends ConsumerWidget {
  const _Results(this.results);

  final MinigameResults results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stat = switch (results.game) {
      Minigame.catchFruit => l10n.statAgility,
      Minigame.memorySong => l10n.statSmarts,
      Minigame.tugOfWar => l10n.statStrength,
    };
    return MessagePanel(
      children: [
        Semantics(header: true, child: Text(l10n.minigameResultsTitle)),
        Text(l10n.minigameScore((results.score * 100).round())),
        if (results.growth > 0) Text(l10n.minigameGrowth(stat, results.growth)),
        Text(l10n.minigameCoins(results.coins)),
        PixelButton(
          onPressed: ref.read(minigameSessionProvider.notifier).close,
          label: l10n.minigameResultsDismiss,
        ),
      ],
    );
  }
}
