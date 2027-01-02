/// The app logo and the colours around it.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/ui/app_logo.dart';
import 'package:shared_app/app_flavor.dart';
import 'package:shared_testing/app_logo.dart';
import 'package:shared_ui/logo_layers.dart';

void main() {
  LogoLayers logo({required bool dev}) {
    return LogoLayers(dev: dev, label: 'logo', size: 72);
  }

  testAppLogo(
    color: AppLogo.color,
    devInsets: LogoLayers.devInsets,
    isDevApp: isDevApp,
    logo: logo,
    name: 'Podkast',
  );

  testWidgets(
    'the microphone has more space at the top',
    (tester) async {
      final drawn = await DrawnLogo.draw(
        tester,
        dev: false,
        logo: logo(dev: false),
      );
      final top = drawn.rows.first;
      final bottom = DrawnLogo.size - 1 - drawn.rows.last;
      expect(bottom, greaterThanOrEqualTo(8));
      expect(top, greaterThan(bottom));
    },
  );
}
