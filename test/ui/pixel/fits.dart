import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Whether the text found by [finder] fits on one line in its box.
bool fits(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  return paragraph.getMaxIntrinsicWidth(double.infinity) <=
          paragraph.size.width + 1e-6 &&
      paragraph.getMinIntrinsicHeight(paragraph.size.width) <=
          paragraph.size.height + 1e-6;
}

/// The style the text found by [finder] is painted with.
TextStyle styleOf(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderParagraph>(finder).text.style!;
