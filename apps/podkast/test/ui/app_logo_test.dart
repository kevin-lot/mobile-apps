/// The app logo and the colours around it.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_testing/support/app_logo_tester.dart';
import 'package:shared_ui/logo_layers.dart';

void main() {
  final appLogoTester = AppLogoTester(
    color: AppLogo.color,
    devInsets: LogoLayers.devInsets,
    isDevApp: isDevApp,
    logo: ({required dev}) => LogoLayers(dev: dev, label: 'logo', size: 72),
    name: 'Podkast',
  );

  appLogoTester.tests.forEach(test);
  appLogoTester.widgetTests.forEach(testWidgets);
}
