/// The top of a podcast’s page: artwork, author, Apple rating, subscribe
/// button, description.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../models/podcast.dart';
import '../../providers/feeds.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../artwork.dart';
import '../formatting.dart';
import '../motion.dart';
import '../subscribe_button.dart';
import '../texts.dart';

class PodcastHeader extends ConsumerWidget {
  const PodcastHeader({
    super.key,
    required this.podcast,
  });

  final Podcast podcast;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final text = Theme.of(context).textTheme;
    final author = podcast.author;
    final description = podcast.description;
    final toSubscribe = _toSubscribe(ref);
    return Padding(
      padding: const EdgeInsets.all(screenMargin),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              // Flies from the tile of the list. The same square as there,
              // the title in it, when there is no artwork.
              FliesWhenVisible(
                child: ArtworkHero(
                  feedUrl: podcast.feedUrl,
                  child: Artwork(
                    fallbackTitle: podcast.title,
                    size: 112,
                    url: podcast.artworkUrl,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(podcast.title, style: text.titleLarge),
                    if (author != null) ...[
                      const SizedBox(height: 4),
                      Text(author, style: text.bodyMedium),
                    ],
                    // Online podcasts only: local folders aren't feeds.
                    if (!podcast.feedUrl.isFolder) _AppleRatingLine(podcast: podcast),
                    if (toSubscribe != null) ...[
                      const SizedBox(height: 12),
                      SubscribeButton(podcast: toSubscribe),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (description != null) ...[
            const SizedBox(height: 16),
            Text(
              plainText(description),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
          ],
        ],
      ),
    );
  }

  /// What the button subscribes to: the podcast, or the feed that its folder
  /// names. Null for a folder of the user.
  Podcast? _toSubscribe(WidgetRef ref) {
    final folder = podcast.feedUrl.folder;
    if (folder == null) return podcast;
    ref.watch(localFolderProvider);
    return switch (ref.watch(localLibraryProvider).feedOf(folder)) {
      final feed? => Podcast(feedUrl: feed, title: podcast.title),
      null => null,
    };
  }
}

/// "★ 4.6 (534)": the podcast's rating on Apple Podcasts (France), shown
/// once known; nothing when Apple has none.
class _AppleRatingLine extends ConsumerWidget {
  const _AppleRatingLine({required this.podcast});

  final Podcast podcast;

  /// 534, 1.2K, 106K.
  static String _compact(
    PodkastTexts texts,
    int n,
  ) {
    if (n < 1000) return '$n';
    final k = n / 1000;
    return texts.thousands(count: k < 10 ? texts.decimal(value: k) : '${k.round()}');
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final rating = ref.watch(appleRatingProvider(podcast)).value;
    if (rating == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final average = context.texts.decimal(value: rating.average);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Tooltip(
        message: context.texts.appleRating,
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(
              Icons.star,
              color: Colors.amber.shade700,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              '$average (${_compact(context.texts, rating.count)})',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
