import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/explanation.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/section_heading.dart';
import 'package:shared_ui/text_link.dart';
import 'package:shared_ui/texts.dart';

import '../models/addresses.dart';
import '../models/podcast.dart';
import 'app_logo.dart';
import 'artwork.dart';
import 'texts.dart';

/// The podcasts of a [PodcastChoicePage] that the user cannot choose.
class OtherPodcasts {
  const OtherPodcasts({
    required this.podcasts,
    required this.title,
    this.text,
  });

  final List<Podcast> podcasts;

  /// Why the user cannot choose them.
  final String? text;

  final String title;
}

/// The user chooses podcasts of a list, then does one action with them. All are
/// chosen at first: design/podkast/feature/subscriptions-transfer.md.
class PodcastChoicePage extends StatefulWidget {
  const PodcastChoicePage({
    super.key,
    required this.icon,
    required this.label,
    required this.onAction,
    required this.podcasts,
    required this.title,
    this.canCancel = false,
    this.explanation,
    this.others,
    this.showServers = false,
    this.waiting = false,
  });

  /// With a "Cancel" beside the action.
  final bool canCancel;

  final String? explanation;
  final IconData icon;

  /// The text of the button for a number of podcasts.
  final String Function(int count) label;

  final ValueChanged<List<Podcast>> onAction;
  final OtherPodcasts? others;
  final List<Podcast> podcasts;

  /// Under each title, the server of the feed: the list comes from someone.
  final bool showServers;

  final String title;

  /// [podcasts] are not known yet.
  final bool waiting;

  @override
  State<PodcastChoicePage> createState() {
    return _PodcastChoicePageState();
  }
}

class _PodcastChoicePageState extends State<PodcastChoicePage> {
  final _left = <FeedUrl>{};

  List<Podcast> get _chosen {
    return [
      for (final podcast in widget.podcasts)
        if (!_left.contains(podcast.feedUrl)) podcast,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final PodcastChoicePage(
      :canCancel,
      :explanation,
      :icon,
      :label,
      :onAction,
      :others,
      :podcasts,
      :title,
      :waiting,
    ) = widget;
    final chosen = _chosen;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: LogoRefresh(
        refreshing: waiting,
        child: CustomScrollView(
          slivers: [
            SliverList.list(
              children: [
                if (explanation != null) Explanation(explanation),
                if (podcasts.isNotEmpty)
                  SectionHeading(
                    context.texts.chosenPodcasts(
                      chosen: chosen.length,
                      total: podcasts.length,
                    ),
                    action: chosen.length == podcasts.length
                        ? TextLink(
                            context.texts.selectNone,
                            onPressed: () => setState(
                              () => _left.addAll([
                                for (final podcast in podcasts) podcast.feedUrl,
                              ]),
                            ),
                          )
                        : TextLink(
                            context.texts.selectAll,
                            onPressed: () => setState(_left.clear),
                          ),
                  ),
              ],
            ),
            SliverList.builder(
              itemBuilder: (context, index) => _choice(podcasts[index]),
              itemCount: podcasts.length,
            ),
            if (others != null && others.podcasts.isNotEmpty) ...[
              SliverToBoxAdapter(child: SectionHeading(others.title)),
              if (others.text case final text?) SliverToBoxAdapter(child: Explanation(text)),
              SliverList.builder(
                itemBuilder: (context, index) => ListTile(
                  enabled: false,
                  leading: _artwork(others.podcasts[index]),
                  title: _titleOf(others.podcasts[index]),
                ),
                itemCount: others.podcasts.length,
              ),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const .symmetric(horizontal: screenMargin, vertical: 8),
          child: Row(
            mainAxisAlignment: .end,
            spacing: 8,
            children: [
              if (canCancel)
                TextButton(
                  onPressed: Navigator.of(context).pop,
                  child: Text(context.sharedTexts.cancel),
                ),
              FilledButton.icon(
                icon: Icon(icon),
                label: Text(label(chosen.length)),
                onPressed: chosen.isEmpty ? null : () => onAction(chosen),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _artwork(Podcast podcast) {
    return Artwork(
      fallbackTitle: podcast.title,
      size: 40,
      url: podcast.artworkUrl,
    );
  }

  Widget _choice(Podcast podcast) {
    return CheckboxListTile(
      onChanged: (chosen) => setState(
        () => chosen ?? false ? _left.remove(podcast.feedUrl) : _left.add(podcast.feedUrl),
      ),
      secondary: _artwork(podcast),
      subtitle: widget.showServers ? Text(podcast.feedUrl.value.host) : null,
      title: _titleOf(podcast),
      value: !_left.contains(podcast.feedUrl),
    );
  }

  Widget _titleOf(Podcast podcast) {
    return Text(
      podcast.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
