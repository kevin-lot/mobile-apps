import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/ui/podcast/podcast_stats.dart';
import 'package:podkast/src/ui/texts.dart';

void main() {
  final texts = lookupPodkastTexts(const Locale('en'));

  group(
    'cadence',
    () {
      test(
        'in words',
        () {
          expect(
            formatCadence(texts, const Duration(days: 1)),
            'Daily',
          );
          expect(
            formatCadence(texts, const Duration(days: 7)),
            'Weekly',
          );
          expect(
            formatCadence(texts, const Duration(days: 14)),
            'Every 2 weeks',
          );
          expect(
            formatCadence(texts, const Duration(days: 30)),
            'Monthly',
          );
          expect(
            formatCadence(texts, const Duration(days: 10)),
            'Every ~10 days',
          );
        },
      );
    },
  );
}
