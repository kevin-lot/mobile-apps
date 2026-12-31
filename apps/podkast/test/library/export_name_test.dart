import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/export_name.dart';

void main() {
  test(
    'names the kind and pads the day',
    () {
      expect(
        exportName(
          at: DateTime(2026, 3, 7),
          extension: 'sqlite',
          kind: 'backup',
        ),
        'podkast-backup-2026-03-07.sqlite',
      );
    },
  );
}
