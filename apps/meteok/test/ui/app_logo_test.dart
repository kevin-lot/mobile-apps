import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/ui/app_logo.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_testing/support/app_logo_tester.dart';
import 'package:shared_ui/logo_layers.dart';

void main() {
  final appLogoTester = AppLogoTester(
    color: AppLogo.color,
    devInsets: LogoLayers.devInsets,
    isDevApp: isDevApp,
    logo: ({required dev}) => LogoLayers(dev: dev, label: 'logo', size: 72),
    name: 'Meteok',
  );

  appLogoTester.tests.forEach(test);
  appLogoTester.widgetTests.forEach(testWidgets);

  test(
    'the screen of the start follows the light and the dark mode',
    () {
      const path = 'android/app/src/main/res/drawable/launch_background.xml';
      expect(
        RegExp('android:drawable="([^"]*)"').allMatches(File(path).readAsStringSync()).map((match) => match[1]),
        ['?android:colorBackground'],
      );
    },
  );
}
