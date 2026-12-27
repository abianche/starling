import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/pet_state.dart';
import '../domain/simulator.dart';
import '../l10n/app_localizations.dart';
import '../state/minigame_session.dart';
import '../state/pet.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// Shows the pet's four needs as bars on a panel at the top of the game.
/// Hidden while it's an egg, which has no needs yet, and during a
/// minigame.
class NeedBarsOverlay extends ConsumerWidget {
  const NeedBarsOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playing = ref.watch(
      minigameSessionProvider.select((session) => session is MinigamePlaying),
    );
    if (playing || ref.watch(petProvider.select((pet) => pet.isEgg))) {
      return const SizedBox.shrink();
    }
    return PixelCanvas(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: PixelPanel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                for (final need in Need.values)
                  NeedBar(
                    need: need,
                    value: ref.watch(
                      petProvider.select((pet) => pet.valueOf(need)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One need's 16×16 icon, label and bar; highlighted while [isLow].
class NeedBar extends StatelessWidget {
  const NeedBar({super.key, required this.need, required this.value});

  final Need need;
  final int value;

  /// Below [lowNeedThreshold] the bar is highlighted.
  bool get isLow => value < lowNeedThreshold;

  static const double iconSize = 16;
  static const double labelWidth = 44;

  static String _iconAsset(Need need) =>
      'assets/images/items/${switch (need) {
        Need.fullness => 'apple',
        Need.energy => 'moon',
        Need.mood => 'sparkle',
        Need.hygiene => 'drop',
      }}.png';

  /// The name of [need].
  static String labelOf(AppLocalizations l10n, Need need) => switch (need) {
    Need.fullness => l10n.needFullness,
    Need.energy => l10n.needEnergy,
    Need.mood => l10n.needMood,
    Need.hygiene => l10n.needHygiene,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = labelOf(l10n, need);
    return Semantics(
      container: true,
      label: isLow
          ? l10n.needBarLowSemantics(label, value)
          : l10n.needBarSemantics(label, value),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [
            Image.asset(
              _iconAsset(need),
              width: iconSize,
              height: iconSize,
              filterQuality: FilterQuality.none,
            ),
            SizedBox(
              width: labelWidth,
              child: Text(
                label,
                style: TextStyle(
                  color: isLow ? PixelPalette.lowText : PixelPalette.ink,
                ),
              ),
            ),
            PixelBar(value: value / statMax, low: isLow),
          ],
        ),
      ),
    );
  }
}
