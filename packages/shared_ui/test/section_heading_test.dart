import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';

import 'support/screen_alone.dart';

void main() {
  final theme = appTheme(brightness: .light, seed: Colors.teal);

  Widget page(
    Widget child, {
    ColorScheme? colors,
  }) {
    return screenAlone(
      Scaffold(
        body: Theme(
          data: colors == null ? theme : theme.copyWith(colorScheme: colors),
          child: child,
        ),
      ),
    );
  }

  TextStyle? styleOf(
    WidgetTester tester,
    String text,
  ) {
    return tester
        .renderObject<RenderParagraph>(
          find.descendant(
            matching: find.byType(RichText),
            of: find.text(text),
          ),
        )
        .text
        .style;
  }

  testWidgets(
    'the title has the color of the app, in a podcast too',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        page(
          const SectionHeading('Up next'),
          colors: .fromSeed(seedColor: Colors.orange),
        ),
      );
      final style = styleOf(tester, 'Up next');
      expect(style?.color, theme.colorScheme.primary);
      final context = tester.element(find.text('Up next'));
      expect(
        style?.fontSize,
        TextTheme.of(context).titleSmall?.fontSize,
      );
      expect(
        tester.getTopLeft(find.text('Up next')).dx,
        screenMargin,
      );
    },
  );

  testWidgets(
    'the action is on the line, its text at the margin',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        page(
          SectionHeading(
            'Up next',
            action: TextLink('Clear', brand: true, onPressed: () {}),
          ),
        ),
      );
      final title = tester.getRect(find.text('Up next'));
      final clear = tester.getRect(find.text('Clear'));
      expect(
        clear.center.dy,
        closeTo(title.center.dy, 1),
      );
      final width = tester.getSize(find.byType(Scaffold)).width;
      expect(clear.right, width - screenMargin);
    },
  );
}
