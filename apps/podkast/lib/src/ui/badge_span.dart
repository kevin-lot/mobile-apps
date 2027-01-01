/// A badge in a line of text: see [BadgeSpan].
library;

import 'package:material_ui/material_ui.dart';

/// A [badge] before the words of a line.
class BadgeSpan extends WidgetSpan {
  BadgeSpan(Widget badge)
    : super(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: badge,
        ),
      );
}
