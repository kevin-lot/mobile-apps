import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/ui/formatting.dart';

void main() {
  test('a count of episodes: singular for one', () {
    expect(formatEpisodeCount(1), '1 episode');
    expect(formatEpisodeCount(12), '12 episodes');
  });

  test('the date of a file: the year alone for 1 January', () {
    expect(formatFileDate(DateTime(2024, 3, 10)), '10 Mar 2024');
    expect(formatFileDate(DateTime(2024)), '2024');
    expect(formatDate(DateTime(2024)), '1 Jan 2024');
  });
}
