import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/messages.dart';

import '../library/share_link.dart';
import '../library/subscriptions_transfer.dart';
import '../models/podcast.dart';
import '../providers/services.dart';
import 'podcast_choice_page.dart';
import 'texts.dart';

/// The podcasts of a link: the user chooses the ones to add.
class SharedPodcastsScreen extends ConsumerStatefulWidget {
  const SharedPodcastsScreen({
    super.key,
    required this.podcasts,
  });

  final List<Podcast> podcasts;

  @override
  ConsumerState<SharedPodcastsScreen> createState() {
    return _SharedPodcastsScreenState();
  }
}

class _SharedPodcastsScreenState extends ConsumerState<SharedPodcastsScreen> {
  /// Once: the podcasts must not move while the app adds them.
  late final _known = {
    for (final podcast in ref.read(subscriptionsProvider).podcasts) podcast.feedUrl.sameFeedKey,
  };

  @override
  Widget build(BuildContext context) {
    final podcasts = [
      for (final podcast in widget.podcasts)
        if (!_isKnown(podcast)) podcast,
    ];
    return PodcastChoicePage(
      canCancel: true,
      explanation: podcasts.isEmpty ? context.texts.linkAllKnown : context.texts.linkHas(count: widget.podcasts.length),
      icon: Icons.add,
      label: (count) => context.texts.addPodcastsButton(count: count),
      onAction: _add,
      others: OtherPodcasts(
        podcasts: [...widget.podcasts.where(_isKnown)],
        title: context.texts.alreadyInLibrary,
      ),
      podcasts: podcasts,
      showServers: true,
      title: context.texts.addPodcasts,
    );
  }

  Future<void> _add(List<Podcast> podcasts) async {
    final messenger = ScaffoldMessenger.of(context);
    final texts = context.texts;
    final feeds = ref.read(feedsProvider);
    final subscriptions = ref.read(subscriptionsProvider);
    // At once: a second tap must not close the page below.
    Navigator.of(context).pop();
    final ImportCount(:added) = await addPodcasts(
      feeds: feeds,
      podcasts: podcasts,
      subscriptions: subscriptions,
    );
    messenger.say(texts.podcastsAdded(count: added));
  }

  bool _isKnown(Podcast podcast) {
    return _known.contains(podcast.feedUrl.sameFeedKey);
  }
}

/// Shows the podcasts of the link in [text], or tells why it has none.
void openShareLink(
  BuildContext context,
  String text,
) {
  switch (readShareLink(text)) {
    case Err(:final failure):
      ScaffoldMessenger.of(context).say(switch (failure) {
        LinkDamaged() => context.texts.linkDamaged,
        LinkTooNew() => context.texts.linkTooNew,
        NoShareLink() => context.texts.linkNone,
      });
    case Ok(value: final podcasts):
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SharedPodcastsScreen(podcasts: podcasts),
        ),
      );
  }
}
