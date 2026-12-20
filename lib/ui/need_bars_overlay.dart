import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/pet_state.dart';
import '../domain/simulator.dart';
import '../l10n/app_localizations.dart';
import '../state/pet.dart';

/// Shows the pet's four needs as bars at the top of the screen.
class NeedBarsOverlay extends ConsumerWidget {
  const NeedBarsOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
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

/// One need's icon, label and bar; highlighted while [isLow].
class NeedBar extends StatelessWidget {
  const NeedBar({super.key, required this.need, required this.value});

  final Need need;
  final int value;

  /// Below [lowNeedThreshold] the bar is highlighted.
  bool get isLow => value < lowNeedThreshold;

  static const Color fillColor = Color(0xFF7FC97F);
  static const Color lowFillColor = Color(0xFFF0803C);

  static const double _iconSize = 32;
  static const double _barWidth = 120;
  static const double _barHeight = 10;

  static String _iconAsset(Need need) =>
      'assets/images/items/${switch (need) {
        Need.fullness => 'apple',
        Need.energy => 'moon',
        Need.mood => 'sparkle',
        Need.hygiene => 'drop',
      }}.png';

  static String _label(AppLocalizations l10n, Need need) => switch (need) {
    Need.fullness => l10n.needFullness,
    Need.energy => l10n.needEnergy,
    Need.mood => l10n.needMood,
    Need.hygiene => l10n.needHygiene,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = _label(l10n, need);
    return Semantics(
      container: true,
      label: isLow
          ? l10n.needBarLowSemantics(label, value)
          : l10n.needBarSemantics(label, value),
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Image.asset(
              _iconAsset(need),
              width: _iconSize,
              height: _iconSize,
              filterQuality: FilterQuality.none,
            ),
            SizedBox(
              width: 80,
              child: Text(
                label,
                style: TextStyle(
                  color: isLow ? lowFillColor : Colors.white,
                  fontWeight: isLow ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
            Container(
              width: _barWidth,
              height: _barHeight,
              decoration: BoxDecoration(
                color: Colors.black45,
                border: Border.all(
                  color: isLow ? lowFillColor : Colors.white,
                  width: isLow ? 2 : 1,
                ),
              ),
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: value / statMax,
                heightFactor: 1,
                child: ColoredBox(color: isLow ? lowFillColor : fillColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
