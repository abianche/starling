import 'package:flutter/widgets.dart';

import '../game/room/room_colors.dart';
import '../l10n/app_localizations.dart';
import 'pixel/pixel_canvas.dart';
import 'pixel/pixel_theme.dart';
import 'pixel/pixel_widgets.dart';

/// Shown instead of the game when the save can't be read. The game doesn't
/// start, so nothing overwrites the save. The background is the splash's.
class UnreadableSaveScreen extends StatelessWidget {
  const UnreadableSaveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: roomWall,
      child: PixelCanvas(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: PixelPanel(
              padding: const EdgeInsets.all(6),
              // A message, not a label: unlike the overlays, its lines wrap.
              child: DefaultTextStyle(
                style: PixelText.body,
                textAlign: TextAlign.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(l10n.unreadableSaveTitle),
                    ),
                    Text(l10n.unreadableSaveBody),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
