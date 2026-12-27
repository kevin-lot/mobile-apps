import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

import '../library/share_link.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import 'formatting.dart';
import 'podcast_choice_page.dart';

/// Copies a link with the podcasts that the user chooses.
class SharePodcastsScreen extends ConsumerWidget {
  const SharePodcastsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const SharePodcastsScreen());

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shareable = ref.watch(shareablePodcastsProvider);
    return PodcastChoicePage(
      icon: Icons.copy,
      label: (_) => 'Copy the link',
      onAction: (podcasts) => _copy(context, podcasts),
      others: OtherPodcasts(
        podcasts: shareable.value?.private ?? const [],
        text:
            'Private or paid podcasts, and podcasts that Podcast Index does '
            'not know or could not check.',
        title: 'Not in the link',
      ),
      podcasts: shareable.value?.public ?? const [],
      title: 'Share podcasts',
      waiting: shareable.isLoading,
    );
  }
}

/// With the steps for a messaging app that shows the link as a text.
Future<void> _copy(BuildContext context, List<Podcast> podcasts) async {
  final messenger = ScaffoldMessenger.of(context);
  await Clipboard.setData(
    ClipboardData(
      text:
          'My podcasts on Podkast:\n${writeShareLink(podcasts)}\n\n'
          'If the link does not open, copy this message. Then in Podkast: '
          'Settings, Import and export subscriptions, Paste the link.',
    ),
  );
  messenger.sayNow('Link copied, with ${formatPodcastCount(podcasts.length)}.');
}
