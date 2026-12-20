import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/care.dart';
import '../l10n/app_localizations.dart';
import '../state/pet.dart';

/// Placeholder overlay that shows the pet's Fullness and gives it a meal, to
/// prove the wiring with the game. Replaced by the need bars and care buttons.
class PlaceholderOverlay extends ConsumerWidget {
  const PlaceholderOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fullness = ref.watch(petProvider.select((pet) => pet.fullness));
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                Text(
                  l10n.placeholderFullness(fullness),
                  style: const TextStyle(color: Colors.white),
                ),
                FilledButton(
                  onPressed: () =>
                      ref.read(petProvider.notifier).care(CareAction.meal),
                  child: Text(l10n.placeholderFeed),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
