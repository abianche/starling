import 'package:flutter/widgets.dart';

import 'pixel_canvas.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// A centred panel with a message and its buttons, over a dimmed room that
/// takes no taps until the panel is gone.
class MessagePanel extends StatelessWidget {
  const MessagePanel({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const ModalBarrier(dismissible: false, color: PixelPalette.dim),
      PixelCanvas(
        // Fills the game and centres the panel on a whole pixel.
        child: WholePixels(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: PixelPanel(
              padding: const EdgeInsets.all(6),
              // A message, not a label: its lines wrap.
              child: DefaultTextStyle(
                style: PixelText.body,
                textAlign: TextAlign.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
