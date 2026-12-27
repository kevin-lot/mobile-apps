import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';
import 'package:shared_ui/texts.dart';

void main() {
  testWidgets('the settings, then the name and the version of the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: sharedTextsDelegates,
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
          localizationsDelegates: sharedTextsDelegates,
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
}
