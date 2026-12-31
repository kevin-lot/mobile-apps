import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/download_plan.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/byte_size.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';

void main() {
  ByteSize mb(int count) {
    return ByteSize(count * 1000 * 1000);
  }

  final reserve = DownloadPlan.reserve;

  test(
    'estimates from the feed size, or the duration, or 50 MB',
    () {
      expect(
        DownloadPlan.estimatedBytes(_episode(size: mb(42))),
        mb(42),
      );
      // An hour at 128 kbit/s.
      expect(
        DownloadPlan.estimatedBytes(
          _episode(
            duration: const Duration(hours: 1),
          ),
        ),
        ByteSize(57600000),
      );
      expect(
        DownloadPlan.estimatedBytes(_episode(size: ByteSize.zero)),
        mb(50),
      );
    },
  );

  test(
    'asks only when less than the reserve would be left',
    () {
      final two = [_episode(size: mb(100)), _episode(size: mb(100))];
      expect(
        DownloadPlan(two, freeBytes: reserve + mb(300)).needsConfirmation,
        isFalse,
      );
      final low = DownloadPlan(two, freeBytes: reserve + mb(100));
      expect(low.needsConfirmation, isTrue);
      expect(low.fits, isTrue);
      final full = DownloadPlan(two, freeBytes: mb(150));
      expect(full.needsConfirmation, isTrue);
      expect(full.fits, isFalse);
    },
  );

  test(
    'unknown free space: nothing asked',
    () {
      final plan = DownloadPlan(
        [_episode(size: mb(100))],
        freeBytes: null,
      );
      expect(plan.needsConfirmation, isFalse);
      expect(plan.fits, isTrue);
    },
  );
}

Episode _episode({
  Duration? duration,
  ByteSize? size,
}) {
  return Episode(
    audioUrl: AudioUrl(Uri.parse('https://example.com/e.mp3')),
    duration: duration,
    guid: EpisodeId('e'),
    sizeInBytes: size,
    title: 'E',
  );
}
