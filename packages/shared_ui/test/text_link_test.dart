import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/app_theme.dart';
import 'package:shared_ui/text_link.dart';

void main() {
  final theme = appTheme(brightness: .light, seed: Colors.teal);
  final colors = theme.colorScheme;

  Future<TextStyle?> pump(
    WidgetTester tester,
    TextLink link,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Center(child: link)),
        theme: theme,
      ),
    );
    return tester
        .renderObject<RenderParagraph>(
          find.descendant(
            matching: find.byType(RichText),
            of: find.text(link.label),
          ),
        )
        .text
        .style;
  }

  testWidgets(
    'underlined, in the primary color; a tap runs it',
    (
      tester,
    ) async {
      var taps = 0;
      final style = await pump(
        tester,
        TextLink('Hide', onPressed: () => taps++),
      );
      expect(style?.color, colors.primary);
      expect(
        style?.decoration,
        TextDecoration.underline,
      );

      await tester.tap(find.text('Hide'));
      expect(taps, 1);
    },
  );

  testWidgets(
    'a touch target of 48 dp, as Android asks',
    (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        TextLink('Clear', brand: true, onPressed: () {}),
      );
      expect(
        tester.getSize(find.byType(TextLink)).height,
        48,
      );
      await expectLater(
        tester,
        meetsGuideline(androidTapTargetGuideline),
      );
      handle.dispose();
    },
  );

  testWidgets(
    'brand: the violet of the app, in a podcast too',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Theme(
              data: theme.copyWith(colorScheme: .fromSeed(seedColor: Colors.orange)),
              child: Center(
                child: TextLink(
                  'Delete all',
                  brand: true,
                  onPressed: () {},
                ),
              ),
            ),
          ),
          theme: theme,
        ),
      );
      final style = tester
          .renderObject<RenderParagraph>(
            find.descendant(
              matching: find.byType(RichText),
              of: find.text('Delete all'),
            ),
          )
          .text
          .style;
      expect(style?.color, colors.primary);
      expect(
        style?.decoration,
        TextDecoration.underline,
      );
    },
  );

  testWidgets(
    'grey and off with no action',
    (tester) async {
      final style = await pump(
        tester,
        const TextLink(
          'Delete all',
          brand: true,
          onPressed: null,
        ),
      );
      expect(
        style?.color,
        colors.onSurface.withValues(alpha: 0.38),
      );
      expect(
        tester.getSemantics(find.byType(TextLink)),
        matchesSemantics(hasEnabledState: true, isButton: true),
      );
    },
  );
}
