import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';

import '../library/share_link.dart';
import '../models/podcast.dart';
import '../providers/feeds.dart';
import 'podcast_choice_page.dart';
import 'texts.dart';

/// Copies a link with the podcasts that the user chooses.
class SharePodcastsScreen extends ConsumerWidget {
  const SharePodcastsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const SharePodcastsScreen());
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final shareable = ref.watch(shareablePodcastsProvider);
    return PodcastChoicePage(
      icon: Icons.copy,
      label: (_) => context.texts.copyLink,
      onAction: (podcasts) => _copy(context, podcasts),
      others: OtherPodcasts(
        podcasts: shareable.value?.private ?? const [],
        text: context.texts.notInLinkText,
        title: context.texts.notInLink,
      ),
      podcasts: shareable.value?.public ?? const [],
      title: context.texts.sharePodcasts,
      waiting: shareable.isLoading,
    );
  }
}

/// With the steps for a messaging app that shows the link as a text.
Future<void> _copy(
  BuildContext context,
  List<Podcast> podcasts,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final texts = context.texts;
  await Clipboard.setData(
    ClipboardData(
      text: texts.shareMessage(link: writeShareLink(podcasts)),
    ),
  );
  messenger.sayNow(texts.linkCopied(count: podcasts.length));
}
