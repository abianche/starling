import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/care.dart';
import '../l10n/app_localizations.dart';
import '../state/pet.dart';

/// Placeholder overlay that gives the pet a meal, to prove the wiring with the
/// game. Replaced by the care buttons.
class PlaceholderOverlay extends ConsumerWidget {
  const PlaceholderOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: () =>
                  ref.read(petProvider.notifier).care(CareAction.meal),
              child: Text(l10n.placeholderFeed),
            ),
          ),
        ),
      ),
    );
  }
}
