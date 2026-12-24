import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/library/download_plan.dart';
import 'package:podkast/src/models/addresses.dart';
import 'package:podkast/src/models/episode.dart';
import 'package:podkast/src/models/ids.dart';

void main() {
  const mb = 1000 * 1000;
  const reserve = DownloadPlan.reserve;

  test('estimates from the feed size, or the duration, or 50 MB', () {
    expect(DownloadPlan.estimatedBytes(_episode(size: 42 * mb)), 42 * mb);
    // An hour at 128 kbit/s.
    expect(
      DownloadPlan.estimatedBytes(_episode(duration: const Duration(hours: 1))),
      57600000,
    );
    expect(DownloadPlan.estimatedBytes(_episode(size: 0)), 50 * mb);
  });

  test('asks only when less than the reserve would be left', () {
    final two = [_episode(size: 100 * mb), _episode(size: 100 * mb)];
    expect(
      DownloadPlan(two, freeBytes: reserve + 300 * mb).needsConfirmation,
      isFalse,
    );
    final low = DownloadPlan(two, freeBytes: reserve + 100 * mb);
    expect(low.needsConfirmation, isTrue);
    expect(low.fits, isTrue);
    final full = DownloadPlan(two, freeBytes: 150 * mb);
    expect(full.needsConfirmation, isTrue);
    expect(full.fits, isFalse);
  });

  test('unknown free space: nothing asked', () {
    final plan = DownloadPlan([_episode(size: 100 * mb)], freeBytes: null);
    expect(plan.needsConfirmation, isFalse);
    expect(plan.fits, isTrue);
  });
}

Episode _episode({Duration? duration, int? size}) => Episode(
  audioUrl: AudioUrl(Uri.parse('https://example.com/e.mp3')),
  duration: duration,
  guid: EpisodeId('e'),
  sizeInBytes: size,
  title: 'E',
);
