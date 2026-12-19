import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../state/feed_count.dart';

/// Placeholder overlay that shows and changes [feedCountProvider], to prove
/// the wiring with the game. Replaced by the need bars and care buttons.
class PlaceholderOverlay extends ConsumerWidget {
  const PlaceholderOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final count = ref.watch(feedCountProvider);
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
                  l10n.placeholderFedCount(count),
                  style: const TextStyle(color: Colors.white),
                ),
                FilledButton(
                  onPressed: ref.read(feedCountProvider.notifier).feed,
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
