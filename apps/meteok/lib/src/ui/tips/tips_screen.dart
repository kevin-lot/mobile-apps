/// The tips of Meteok: see [TipsScreen].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/tips_page.dart';

import '../texts.dart';
import 'place_tips.dart';
import 'view_tips.dart';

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
          builder: ViewsTip.new,
          duration: const Duration(seconds: 10),
          still: const TipTime(1.05),
          text: texts.tipViewsText,
          title: texts.tipViewsTitle,
        ),
        Tip(
          builder: SavedPlacesTip.new,
          duration: const Duration(milliseconds: 6500),
          still: const TipTime(2.1),
          text: texts.tipPlacesText,
          title: texts.savedPlaces,
        ),
      ],
    );
  }
}
