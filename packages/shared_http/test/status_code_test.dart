import 'package:flutter_test/flutter_test.dart';
import 'package:shared_http/status_code.dart';

void main() {
  test(
    'a status has 3 digits',
    () {
      expect(StatusCode(404), StatusCode.notFound);
      expect(StatusCode(999).value, 999);
      for (final wrong in [-1, 0, 99, 1000]) {
        expect(
          () => StatusCode(wrong),
          throwsArgumentError,
        );
      }
    },
  );
}
