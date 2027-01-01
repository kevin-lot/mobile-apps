/// The tips of Podkast: see [TipsScreen].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tips_page.dart';

import '../texts.dart';
import 'category_tips.dart';
import 'episode_tips.dart';

/// The gestures that no button shows, one page for each view.
class TipsScreen extends StatelessWidget {
  const TipsScreen({super.key});

  static Route<void> route() {
    return MaterialPageRoute(builder: (_) => const TipsScreen());
  }

  @override
  Widget build(BuildContext context) {
    final texts = context.texts;
    return TipsPage(
      tips: [
        Tip(
          builder: PodcastsTip.new,
          duration: const Duration(milliseconds: 10150),
          still: const TipTime(1.7),
          text: texts.tipPodcastsText,
          title: texts.podcasts,
        ),
        Tip(
          builder: RefreshTip.new,
          duration: const Duration(milliseconds: 5500),
          isFramed: false,
          still: const TipTime(1.8),
          text: texts.tipRefreshText,
          title: texts.tipRefreshTitle,
        ),
        Tip(
          builder: SelectTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(5.2),
          text: texts.tipSelectText,
          title: texts.tipSelectTitle,
        ),
        Tip(
          builder: StorageTip.new,
          duration: const Duration(milliseconds: 11600),
          still: const TipTime(4.9),
          text: texts.tipStorageText,
          title: texts.storage,
        ),
        Tip(
          builder: QueueTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.1),
          text: texts.tipQueueText,
          title: texts.upNext,
        ),
        Tip(
          builder: ButtonNameTip.new,
          duration: const Duration(milliseconds: 4500),
          still: const TipTime(2.5),
          text: texts.tipButtonText,
          title: texts.tipButtonTitle,
        ),
      ],
    );
  }
}
