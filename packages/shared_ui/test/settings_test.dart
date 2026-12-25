import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';

void main() {
  testWidgets('the settings, then the name and the version of the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SettingsPage(
          app: 'Podmeteo',
          children: [
            SectionHeading('Online'),
            ListTile(title: Text('Key')),
          ],
        ),
      ),
    );
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(top('Settings'), lessThan(top('Online')));
    expect(top('Online'), lessThan(top('Key')));
    expect(top('Key'), lessThan(top('Podmeteo dev')));
  });

  testWidgets(
    'the sources: a section, then one on each line, as the settings',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(
            app: 'Podmeteo',
            children: [
              SectionHeading('Online'),
              ListTile(
                leading: Icon(Icons.key),
                subtitle: Text('Saved'),
                title: Text('Key'),
              ),
              SourcesSection(['Rain: a.example', 'Map: b.example']),
            ],
          ),
        ),
      );
      final sources = find.text('Rain: a.example\nMap: b.example');
      expect(
        tester.getTopLeft(find.text('Sources')).dx,
        tester.getTopLeft(find.text('Online')).dx,
      );
      expect(
        tester.getTopLeft(sources).dx,
        tester.getTopLeft(find.text('Saved')).dx,
      );
      TextStyle? styleOf(Finder text) => tester
          .renderObject<RenderParagraph>(
            find.descendant(matching: find.byType(RichText), of: text),
          )
          .text
          .style;
      final line = styleOf(sources);
      final second = styleOf(find.text('Saved'));
      expect(line?.color, isNotNull);
      expect((line?.color, line?.fontSize), (second?.color, second?.fontSize));
    },
  );

  group('the target', () {
    const key = ValueKey('target');

    Future<void> open(WidgetTester tester, {bool reduceMotion = false}) =>
        tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(disableAnimations: reduceMotion),
              child: child ?? const SizedBox(),
            ),
            home: SettingsPage(
              app: 'Podmeteo',
              target: key,
              children: [
                for (var i = 0; i < 30; i++) ListTile(title: Text('Line $i')),
                const ListTile(key: key, title: Text('Folder')),
              ],
            ),
          ),
        );

    double alpha(WidgetTester tester) =>
        tester
            .widget<Material>(
              find
                  .ancestor(
                    matching: find.byType(Material),
                    of: find.byKey(key),
                  )
                  .first,
            )
            .color
            ?.a ??
        fail('The line has a color');

    testWidgets('the page scrolls to it, and it blinks three times', (
      tester,
    ) async {
      await open(tester);
      expect(alpha(tester), 0);
      var blinks = 0;
      var lit = false;
      for (var time = 0; time < 3200; time += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        final now = alpha(tester) > 0.5;
        if (now && !lit) blinks++;
        lit = now;
      }
      expect(blinks, 3);
      expect(alpha(tester), moreOrLessEquals(0));
      expect(find.byKey(key).hitTestable(), findsOneWidget);
      // Nothing moves after that.
      expect(await tester.pumpAndSettle(), 1);
    });

    testWidgets('with no animations, it stays lit, then goes out', (
      tester,
    ) async {
      await open(tester, reduceMotion: true);
      await tester.pump();
      expect(find.byKey(key).hitTestable(), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        expect(alpha(tester), 1);
        await tester.pump(const Duration(milliseconds: 500));
      }
      await tester.pump(const Duration(milliseconds: 1500));
      expect(alpha(tester), 0);
    });
  });
}
