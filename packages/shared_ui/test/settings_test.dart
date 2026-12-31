import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/settings.dart';
import 'package:shared_ui/texts.dart';

void main() {
  testWidgets(
    'the settings, then the version and the sources, one on each '
    'line',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsPage(
            app: 'Podmeteo',
            sources: ['Rain: a.example', 'Map: b.example'],
            children: [
              SectionHeading('Online'),
              ListTile(title: Text('Key')),
            ],
          ),
          localizationsDelegates: sharedTextsDelegates,
        ),
      );
      final tops = [
        for (final text in [
          'Settings',
          'Online',
          'Key',
          'Other',
          'Version',
          'Podmeteo dev',
          'Sources',
          'Rain: a.example\nMap: b.example',
        ])
          tester.getTopLeft(find.text(text)).dy,
      ];
      expect(tops, [...tops]..sort());
    },
  );
}
