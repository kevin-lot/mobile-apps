/// The tips of Meteok: see [TipsScreen].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tips_page.dart';

import '../texts.dart';
import 'place_tips.dart';
import 'view_tips.dart';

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
          builder: ChangeViewTip.new,
          duration: const Duration(milliseconds: 7500),
          still: const TipTime(1.25),
          text: texts.tipViewText,
          title: texts.tipViewTitle,
        ),
        Tip(
          builder: RefreshTip.new,
          duration: const Duration(milliseconds: 6000),
          still: const TipTime(1.8),
          text: texts.tipRefreshText,
          title: texts.tipRefreshTitle,
        ),
        Tip(
          builder: ChoosePlaceTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.4),
          text: texts.tipPlaceText,
          title: texts.tipPlaceTitle,
        ),
        Tip(
          builder: ArrangePlacesTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.1),
          text: texts.tipPlacesText,
          title: texts.tipPlacesTitle,
        ),
      ],
    );
  }
}
