import 'package:flutter_test/flutter_test.dart';
import 'package:shared_app/app_flavor.dart';

void main() {
  test(
    'without the flavor dev, the app has its official name',
    () {
      expect(isDevApp, isFalse);
      expect(appTitle('Podkast'), 'Podkast');
    },
  );
}
