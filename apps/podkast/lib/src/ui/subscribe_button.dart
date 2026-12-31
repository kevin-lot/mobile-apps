import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/messages.dart';
import 'package:shared_ui/texts.dart';

import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';
import 'texts.dart';

/// Subscribes to a podcast, or unsubscribes and asks whether to keep the
/// downloads. Also on the page of a folder that names its feed.
class SubscribeButton extends ConsumerWidget {
  const SubscribeButton({
    super.key,
    required this.podcast,
  });

  final Podcast podcast;

  /// Null when the user stays subscribed.
  static Future<_Files?> _ask(
    BuildContext context,
    int count,
  ) {
    return showDialog(
      builder: (context) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(context.sharedTexts.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(_Files.delete),
            child: Text(context.texts.delete),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(_Files.keep),
            child: Text(context.texts.keep),
          ),
        ],
        content: Text(context.texts.keepFilesText(count: count)),
        title: Text(context.texts.keepFilesQuestion(count: count)),
      ),
      context: context,
    );
  }

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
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
      final feed = podcast.feedUrl;
      final messenger = ScaffoldMessenger.of(context);
      final texts = context.texts;
      final count = downloads.filesOf(feed).length;
      final choice = count == 0 ? _Files.keep : await _ask(context, count);
      if (choice == null) return;
      await downloads.cancelAllFor(feed);
      if (choice == .delete) {
        final left = await downloads.deleteAll(downloads.filesOf(feed));
        // Still subscribed: the app can try again.
        if (left > 0) {
          return messenger.sayNow(texts.episodesNotDeleted(count: left));
        }
      }
      await subscriptions.unsubscribe(feed);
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

/// What becomes of the downloads of a podcast that the user leaves.
enum _Files { keep, delete }

/// [text] in the width of the two labels: a tap does not move the
/// buttons next to it.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Stack(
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
                  fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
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
}
