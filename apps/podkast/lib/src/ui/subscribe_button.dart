import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'texts.dart';

/// Subscribes to a podcast, or unsubscribes. The files in the folder stay:
/// they come back as a podcast of the folder. Shown on a podcast's page, and
/// on the page of a folder that names its feed.
class SubscribeButton extends ConsumerWidget {
  const SubscribeButton({super.key, required this.podcast});

  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptions = ref.watch(subscriptionsProvider);
    final downloads = ref.watch(downloadsProvider);
    final feeds = ref.watch(feedsProvider);
    final subscribed = ref.watch(isSubscribedProvider(podcast.feedUrl));

    Future<void> toggle() async {
      if (!subscribed) {
        await subscriptions.subscribe(podcast);
        // A folder names only the feed: its episodes are not known yet.
        return feeds.refreshStale([podcast]);
      }
      await downloads.cancelAllFor(podcast.feedUrl);
      await subscriptions.unsubscribe(podcast.feedUrl);
    }

    return subscribed
        ? OutlinedButton.icon(
            icon: const Icon(Icons.check),
            label: _Label(context.texts.subscribed),
            onPressed: toggle,
          )
        : FilledButton.icon(
            icon: const Icon(Icons.add),
            label: _Label(context.texts.subscribe),
            onPressed: toggle,
          );
  }
}

/// [text] in the width of the two labels: a tap does not move the
/// buttons next to it.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: .center,
    children: [
      for (final label in [context.texts.subscribe, context.texts.subscribed])
        Visibility(
          maintainAnimation: true,
          maintainSize: true,
          maintainState: true,
          visible: false,
          // Not a Text: a search for the label finds only the shown one.
          child: RichText(
            maxLines: 1,
            text: TextSpan(
              // A Text is bold with the Android setting "Bold text": this label
              // must be bold too.
              style: DefaultTextStyle.of(context).style.copyWith(
                fontWeight: MediaQuery.boldTextOf(context)
                    ? FontWeight.bold
                    : null,
              ),
              text: label,
            ),
            textScaler: MediaQuery.textScalerOf(context),
          ),
        ),
      Text(text),
    ],
  );
}
