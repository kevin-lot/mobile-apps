/// An episode in a list across podcasts: see design/design-system.md.
library;

import 'package:material_ui/material_ui.dart';

import '../models/podcast_episode.dart';
import 'artwork.dart';
import 'podcast_colors.dart';
import 'selection_scaffold.dart';

/// A row of [item] in its podcast's colours: a strip on the left, and its
/// icons. Under the title: the [badge], the podcast and the [detail].
class EpisodeRow extends StatelessWidget {
  const EpisodeRow({
    super.key,
    required this.item,
    this.badge,
    this.detail,
    this.onTap,
    this.selection,
  });

  static const _artworkSize = 48.0;

  final Widget? badge;
  final String? detail;
  final PodcastEpisode item;

  /// Outside a selection.
  final VoidCallback? onTap;

  /// Null: the row cannot be selected.
  final SelectableRow? selection;

  @override
  Widget build(BuildContext context) {
    return PodcastColors(
      podcast: item.podcast,
      child: Builder(builder: _row),
    );
  }

  Widget _row(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final badge = this.badge;
    final detail = this.detail;
    final selection = this.selection;
    final selecting = selection?.isSelecting ?? false;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(
            color: primary,
            width: 4,
          ),
        ),
      ),
      key: const ValueKey('podcast-strip'),
      child: ListTileTheme.merge(
        iconColor: primary,
        child: ListTile(
          leading: switch (selection) {
            final row? when row.isSelecting => SelectionCheck(
              isSelected: row.isSelected,
              size: _artworkSize,
            ),
            _ => Artwork(size: _artworkSize, url: item.artworkUrl),
          },
          onLongPress: selection?.onLongPress,
          onTap: selecting ? selection?.onSelect : onTap,
          selected: selection?.isSelected ?? false,
          selectedTileColor: SelectionCheck.rowColor(context),
          subtitle: Text.rich(
            TextSpan(
              children: [
                if (badge != null)
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: badge,
                    ),
                  ),
                TextSpan(text: detail == null ? item.podcast.title : '${item.podcast.title} · $detail'),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          title: Text(
            item.episode.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
