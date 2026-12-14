import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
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
            SettingsSection('Online'),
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

  testWidgets('the sources, one on each line', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SourcesTile(['Rain: a.example', 'Map: b.example']),
        ),
      ),
    );
    expect(find.text('Sources'), findsOneWidget);
    expect(find.text('Rain: a.example\nMap: b.example'), findsOneWidget);
  });
}
