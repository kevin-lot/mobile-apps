import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meteok/src/ui/texts.dart';

void main() {
  final texts = lookupMeteokTexts(const Locale('en'));

  test(
    'the number of saved places: none, one, more',
    () {
      expect(
        texts.savedPlacesCount(count: 0),
        contains('where the phone is'),
      );
      expect(
        texts.savedPlacesCount(count: 1),
        '1 place',
      );
      expect(
        texts.savedPlacesCount(count: 3),
        '3 places',
      );
    },
  );

  test(
    'the degrees for a screen reader',
    () {
      expect(texts.degrees(count: 1), '1 degree');
      expect(texts.degrees(count: -3), '-3 degrees');
      expect(
        texts.degreesRange(highest: 9, lowest: 3),
        'from 3 to 9 degrees',
      );
    },
  );

  test(
    'a count in French',
    () {
      final french = lookupMeteokTexts(const Locale('fr'));
      expect(
        french.savedPlacesCount(count: 0),
        startsWith('Aucun'),
      );
      expect(
        french.savedPlacesCount(count: 1),
        '1 lieu',
      );
      expect(
        french.savedPlacesCount(count: 3),
        '3 lieux',
      );
      expect(french.degrees(count: 0), '0 degré');
    },
  );

  test(
    'how to get a key has the link to the website, in each language',
    () {
      for (final locale in MeteokTexts.supportedLocales) {
        final texts = lookupMeteokTexts(locale);
        expect(
          texts.portalHow(website: 'LINK'),
          contains('LINK'),
        );
        expect(
          texts.rainbowHow(website: 'LINK'),
          contains('LINK'),
        );
      }
    },
  );
}
