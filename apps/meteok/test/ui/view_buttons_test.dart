import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:meteok/src/ui/texts.dart';
import 'package:meteok/src/ui/view_buttons.dart';
import 'package:shared_testing/roboto.dart';
import 'package:shared_ui/home_bar.dart';

void main() {
  setUpAll(loadRoboto);

  for (final (name, width, letters) in const [
    ('a narrow screen', 320.0, 1.0),
    ('large letters', 411.0, 2.0),
  ]) {
    testWidgets(
      '$name, in French: the two labels stay on one line',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 700);
        tester.platformDispatcher.textScaleFactorTestValue = letters;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              appBar: HomeBar(
                isLow: false,
                logo: (size) => SizedBox.square(dimension: size),
                onSettings: () {},
                title: KindButtons(onSelected: (_) {}, selected: .rain),
              ),
            ),
            locale: const Locale('fr'),
            localizationsDelegates: meteokTextsDelegates,
            supportedLocales: const [Locale('fr')],
          ),
        );
        expect(
          tester.getSize(find.text('Température')).height,
          tester.getSize(find.text('Pluie')).height,
        );
        expect(
          tester.getRect(find.byType(KindButtons)).right,
          lessThanOrEqualTo(tester.getRect(find.byTooltip('Paramètres')).left),
        );
      },
    );
  }
}
