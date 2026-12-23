import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../state/pet.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_widgets.dart';

/// Tells the player to warm the egg, at the bottom of the game where the care
/// buttons go once it hatches.
class EggHintOverlay extends ConsumerWidget {
  const EggHintOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(petProvider.select((pet) => pet.isEgg))) {
      return const SizedBox.shrink();
    }
    return PixelCanvas(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: PixelPanel(child: Text(AppLocalizations.of(context).eggHint)),
        ),
      ),
    );
  }
}
