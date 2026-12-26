import 'package:flutter/widgets.dart';

import 'pixel_canvas.dart';
import 'pixel_theme.dart';
import 'pixel_widgets.dart';

/// A centred panel with a message and its buttons, over a dimmed room that
/// takes no taps until the panel is gone. With [showPet], the room isn't dimmed
/// and the panel is at the bottom, clear of the pet.
class MessagePanel extends StatelessWidget {
  const MessagePanel({required this.children, this.showPet = false, super.key});

  final List<Widget> children;
  final bool showPet;

  @override
  Widget build(BuildContext context) {
    final panel = Padding(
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
    );
    return Stack(
      children: [
        ModalBarrier(
          dismissible: false,
          color: showPet ? null : PixelPalette.dim,
        ),
        PixelCanvas(
          child: showPet
              ? Align(
                  alignment: Alignment.bottomCenter,
                  child: WholePixels(child: panel),
                )
              // Fills the game and centres the panel on a whole pixel.
              : WholePixels(child: panel),
        ),
      ],
    );
  }
}
