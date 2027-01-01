/// The tips of Podkast: see [TipsScreen].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tips_page.dart';

import '../texts.dart';
import 'category_tips.dart';
import 'episode_tips.dart';

/// The gestures that no button shows, one page for each.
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
          builder: SelectTip.new,
          duration: const Duration(seconds: 6),
          still: const TipTime(4.4),
          text: texts.tipSelectText,
          title: texts.tipSelectTitle,
        ),
        Tip(
          builder: SelectRangeTip.new,
          duration: const Duration(seconds: 6),
          still: const TipTime(3.8),
          text: texts.tipRangeText,
          title: texts.tipRangeTitle,
        ),
        Tip(
          builder: MovePodcastTip.new,
          duration: const Duration(milliseconds: 5000),
          still: const TipTime(2.2),
          text: texts.tipPodcastText,
          title: texts.tipPodcastTitle,
        ),
        Tip(
          builder: NewCategoryTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.6),
          text: texts.tipNewCategoryText,
          title: texts.tipNewCategoryTitle,
        ),
        Tip(
          builder: MoveCategoryTip.new,
          duration: const Duration(milliseconds: 5000),
          still: const TipTime(2),
          text: texts.tipCategoryText,
          title: texts.tipCategoryTitle,
        ),
        Tip(
          builder: QueueTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.1),
          text: texts.tipQueueText,
          title: texts.tipQueueTitle,
        ),
        Tip(
          builder: RefreshTip.new,
          duration: const Duration(milliseconds: 5500),
          still: const TipTime(1.8),
          text: texts.tipRefreshText,
          title: texts.tipRefreshTitle,
        ),
        Tip(
          builder: StorageTip.new,
          duration: const Duration(milliseconds: 5500),
          still: const TipTime(3),
          text: texts.tipStorageText,
          title: texts.tipStorageTitle,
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
