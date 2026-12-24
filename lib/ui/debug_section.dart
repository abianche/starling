import 'package:flutter/widgets.dart';

/// A title over a row of buttons that wraps, in the debug panel and pet lab.
class DebugSection extends StatelessWidget {
  const DebugSection({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title),
        Wrap(spacing: 4, children: children),
      ],
    ),
  );
}
