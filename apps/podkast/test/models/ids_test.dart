import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/models/ids.dart';

void main() {
  test(
    'the identifier of an episode is a text that is not empty',
    () {
      expect(EpisodeId('ep-1').value, 'ep-1');
      expect(
        EpisodeId.tryParse('ep-1'),
        EpisodeId('ep-1'),
      );
      expect(EpisodeId.tryParse(''), isNull);
      expect(EpisodeId.tryParse(null), isNull);
      expect(() => EpisodeId(''), throwsArgumentError);
    },
  );

  test(
    'the identifiers of the directories are positive',
    () {
      expect(ItunesId(1).value, 1);
      expect(PodcastIndexId(1).value, 1);
      for (final value in [null, 0, -1]) {
        expect(ItunesId.tryParse(value), isNull);
        expect(PodcastIndexId.tryParse(value), isNull);
      }
      expect(() => ItunesId(0), throwsArgumentError);
      expect(
        () => PodcastIndexId(0),
        throwsArgumentError,
      );
    },
  );
}
