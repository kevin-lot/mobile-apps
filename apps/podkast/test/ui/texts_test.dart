import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:podkast/src/playback/playback_failure.dart';
import 'package:podkast/src/ui/player/controls.dart';
import 'package:podkast/src/ui/texts.dart';
import 'package:shared_ui/texts.dart';

void main() {
  final french = lookupPodkastTexts(const Locale('fr'));
  final texts = lookupPodkastTexts(const Locale('en'));

  test(
    'a count of episodes: singular for one',
    () {
      expect(
        texts.episodeCount(count: 1),
        '1 episode',
      );
      expect(
        texts.episodeCount(count: 12),
        '12 episodes',
      );
      expect(
        texts.episodesDownloadQuestion(count: 1),
        'Download 1 episode?',
      );
      expect(
        texts.episodesDownloadQuestion(count: 3),
        'Download 3 episodes?',
      );
    },
  );

  test(
    'the button of a link: no number with nothing chosen',
    () {
      expect(texts.addPodcastsButton(count: 0), 'Add');
      expect(
        texts.addPodcastsButton(count: 1),
        'Add 1 podcast',
      );
      expect(
        texts.addPodcastsButton(count: 2),
        'Add 2 podcasts',
      );
    },
  );

  test(
    'a download with little space: one episode has no number',
    () {
      expect(
        texts.spaceLittleText(count: 1, left: '1 MB', size: '40 MB'),
        'This episode: about 40 MB. Only 1 MB would be left on this phone.',
      );
      expect(
        texts.spaceMissingText(count: 2, free: '1 MB', size: '40 MB'),
        '2 episodes: about 40 MB, but only 1 MB is free on this phone.',
      );
    },
  );

  test(
    'a playback that fails: the words of the player, or ours',
    () {
      expect(
        playbackProblem(texts, const EpisodeNotLoaded()),
        'Playback failed',
      );
      expect(
        playbackProblem(texts, const EpisodeNotLoaded('Gone')),
        'Gone',
      );
      expect(
        playbackProblem(texts, const PlaybackCut('Source error')),
        'Playback stopped: Source error',
      );
    },
  );

  test(
    'a count in French: 0 is singular',
    () {
      expect(
        french.podcastsAdded(count: 0),
        '0 podcast ajouté.',
      );
      expect(
        french.podcastsAdded(count: 1),
        '1 podcast ajouté.',
      );
      expect(
        french.podcastsAdded(count: 2),
        '2 podcasts ajoutés.',
      );
      expect(
        french.addPodcastsButton(count: 0),
        'Ajouter',
      );
    },
  );

  test(
    'the message of a link names the texts of the settings',
    () {
      for (final (texts, sharedTexts) in [
        (texts, lookupSharedTexts(const Locale('en'))),
        (french, lookupSharedTexts(const Locale('fr'))),
      ]) {
        final steps = [
          sharedTexts.settings,
          texts.importAndExportSubscriptions,
          texts.pasteLink,
        ].join(', ');
        expect(
          texts.shareMessage(link: 'podkast://a'),
          endsWith('$steps.'),
        );
      }
    },
  );

  test(
    'how to get a key has the link to the website, in each language',
    () {
      for (final texts in [texts, french]) {
        expect(
          texts.keyHow(website: 'LINK'),
          contains('LINK'),
        );
      }
    },
  );
}
