import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/ui/formatting.dart';
import 'package:podkast/src/ui/texts.dart';

void main() {
  final english = lookupPodkastTexts(const Locale('en'));
  final french = lookupPodkastTexts(const Locale('fr'));

  setUpAll(initializeDateFormatting);

  test(
    'the size of a file',
    () {
      expect(
        english.formatBytes(ByteSize(512)),
        '512 B',
      );
      expect(
        english.formatBytes(ByteSize(2048)),
        '2 KB',
      );
      expect(
        english.formatBytes(ByteSize(1023 * 1024)),
        '1023 KB',
      );
      expect(
        english.formatBytes(ByteSize(45 * 1024 * 1024)),
        '45 MB',
      );
      expect(
        english.formatBytes(ByteSize(1395864371)),
        '1.3 GB',
      );
      expect(
        french.formatBytes(ByteSize(1395864371)),
        startsWith('1,3'),
      );
    },
  );

  test(
    'a duration: hours, minutes or seconds',
    () {
      expect(
        english.formatDuration(const Duration(hours: 1, minutes: 5)),
        '1 h 05 min',
      );
      expect(
        english.formatDuration(const Duration(minutes: 42)),
        '42 min',
      );
      expect(
        english.formatDuration(const Duration(seconds: 30)),
        '30 s',
      );
    },
  );

  test(
    'the date of a file: the year alone for 1 January',
    () {
      expect(
        english.formatFileDate(DateTime(2024, 3, 10)),
        '10 Mar 2024',
      );
      expect(
        english.formatFileDate(DateTime(2024)),
        '2024',
      );
      expect(
        english.formatDate(DateTime(2024)),
        '1 Jan 2024',
      );
      expect(
        french.formatDate(DateTime(2024, 3, 10)),
        '10 mars 2024',
      );
    },
  );

  test(
    'formatPosition uses clock style',
    () {
      expect(formatPosition(Duration.zero), '0:00');
      expect(
        formatPosition(const Duration(minutes: 2, seconds: 3)),
        '2:03',
      );
      expect(
        formatPosition(
          const Duration(
            hours: 1,
            minutes: 2,
            seconds: 3,
          ),
        ),
        '1:02:03',
      );
    },
  );
}
