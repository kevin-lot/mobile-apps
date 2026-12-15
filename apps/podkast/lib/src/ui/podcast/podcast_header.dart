/// The top of a podcast’s page: artwork, author, Apple rating, subscribe and
/// save buttons, description.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../models/podcast.dart';
import '../../providers/feeds.dart';
import '../artwork.dart';
import '../formatting.dart';
import '../motion.dart';
import '../subscribe_button.dart';
import 'save_to_device.dart';

class PodcastHeader extends ConsumerWidget {
  const PodcastHeader({
    super.key,
    required this.podcast,
    this.onSave,
    this.saveEnabled = true,
  });

  /// Saves the podcast to the phone; no save button when null.
  final VoidCallback? onSave;

  final Podcast podcast;

  /// False during a selection: the button stays, disabled, so the episodes
  /// do not move under the finger.
  final bool saveEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final author = podcast.author;
    final description = podcast.description;
    final online = !podcast.feedUrl.isScheme('file');
    return Padding(
      padding: const EdgeInsets.all(screenMargin),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              // Flies from the tile of the grid. The same square as there,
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
                    if (online) ...[
                      _AppleRatingLine(podcast: podcast),
                      const SizedBox(height: 12),
                      // On one line when they fit; if not, the save goes under.
                      Wrap(
                        crossAxisAlignment: .center,
                        runSpacing: 8,
                        spacing: 8,
                        children: [
                          SubscribeButton(podcast: podcast),
                          // Not an empty child: it could wrap to a blank row.
                          if (SaveButton.shownFor(ref, podcast, onSave))
                            SaveButton(
                              enabled: saveEnabled,
                              onSave: onSave,
                              podcast: podcast,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          // Under the save button: the progress of what it started.
          if (online) ArchiveBanner(podcast: podcast),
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
}

/// "★ 4.6 (534)": the podcast's rating on Apple Podcasts (France), shown
/// once known; nothing when Apple has none.
class _AppleRatingLine extends ConsumerWidget {
  const _AppleRatingLine({required this.podcast});

  final Podcast podcast;

  /// 534, 1.2K, 106K.
  static String _compact(int n) {
    if (n < 1000) return '$n';
    final k = n / 1000;
    return k < 10 ? '${k.toStringAsFixed(1)}K' : '${k.round()}K';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rating = ref.watch(appleRatingProvider(podcast)).value;
    if (rating == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final average = rating.average.toStringAsFixed(1);
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Tooltip(
        message: 'Apple Podcasts rating (France)',
        child: Row(
          mainAxisSize: .min,
          children: [
            Icon(Icons.star, color: Colors.amber.shade700, size: 16),
            const SizedBox(width: 4),
            Text(
              '$average (${_compact(rating.count)})',
              style: theme.textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}
