import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/texts.dart';

void main() {
  for (final (name, window, height, logo) in const [
    ('portrait', Size(400, 800), 56.0, 32.0),
    ('landscape: lower', Size(800, 400), 48.0, 24.0),
    ('nearly square: as in portrait', Size(800, 700), 56.0, 32.0),
    ('small landscape: as in portrait', Size(500, 300), 56.0, 32.0),
  ]) {
    testWidgets(
      name,
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = window;
        addTearDown(tester.view.reset);
        var opened = 0;
        const mark = ValueKey('mark');
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                appBar: HomeBar(
                  isLow: isLandscape(context),
                  logo: (size) => SizedBox.square(dimension: size, key: mark),
                  onSettings: () => opened++,
                  title: const Text('Home'),
                ),
              ),
            ),
            localizationsDelegates: sharedTextsDelegates,
          ),
        );
        expect(
          tester.getSize(find.byType(AppBar)).height,
          height,
        );
        expect(
          tester.getSize(find.byKey(mark)),
          Size.square(logo),
        );
        // Only the button opens the settings.
        await tester.tapAt(tester.getCenter(find.byKey(mark)));
        expect(opened, 0);
        await tester.tap(find.byTooltip('Settings'));
        expect(opened, 1);
        expect(
          tester.getCenter(find.byTooltip('Settings')).dx,
          greaterThan(tester.getCenter(find.text('Home')).dx),
        );
      },
    );
  }
}
