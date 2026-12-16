import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/podcast.dart';
import '../providers/services.dart';
import '../providers/state.dart';

const _subscribe = 'Subscribe';

/// The longer label: [_Label] keeps its width.
const _subscribed = 'Subscribed';

/// Subscribes to a podcast, or unsubscribes. The files in the folder stay:
/// they come back as a podcast of the folder. Shown on a podcast's page only.
class SubscribeButton extends ConsumerWidget {
  const SubscribeButton({super.key, required this.podcast});

  final Podcast podcast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subscriptions = ref.watch(subscriptionsProvider);
    final downloads = ref.watch(downloadsProvider);
    final subscribed = ref.watch(isSubscribedProvider(podcast.feedUrl));

    Future<void> toggle() async {
      if (!subscribed) return subscriptions.subscribe(podcast);
      await downloads.cancelAllFor(podcast.feedUrl);
      await subscriptions.unsubscribe(podcast.feedUrl);
    }

    return subscribed
        ? OutlinedButton.icon(
            icon: const Icon(Icons.check),
            label: const _Label(_subscribed),
            onPressed: toggle,
          )
        : FilledButton.icon(
            icon: const Icon(Icons.add),
            label: const _Label(_subscribe),
            onPressed: toggle,
          );
  }
}

/// [text] in the width of the longest label: a tap does not move the
/// buttons next to it.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: .center,
    children: [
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
            text: _subscribed,
          ),
          textScaler: MediaQuery.textScalerOf(context),
        ),
      ),
      Text(text),
    ],
  );
}
