import 'dart:math';

import 'package:flutter/widgets.dart';

/// Counts the on-screen keyboard as covered space, so a `PixelCanvas` in
/// [child] lays its content out above it.
class AboveKeyboard extends StatelessWidget {
  const AboveKeyboard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(
          bottom: max(media.padding.bottom, media.viewInsets.bottom),
        ),
      ),
      child: child,
    );
  }
}
