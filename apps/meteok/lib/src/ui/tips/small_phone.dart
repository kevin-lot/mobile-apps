/// The first screen of Meteok in the tips: see [SmallPhone].
library;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/home_bar.dart';
import 'package:shared_ui/layout.dart';
import 'package:shared_ui/tip_parts.dart';
import 'package:shared_ui/tips_page.dart';

import '../app_logo.dart';
import '../rain_view.dart';
import '../view_buttons.dart';

/// The page of a view on the [SmallPhone]. [beside] is its place: 0 on the
/// screen, 1 at the right of it.
class SmallPage extends StatelessWidget {
  const SmallPage({
    super.key,
    required this.child,
    this.beside = 0,
  });

  final double beside;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: SmallPhone.size.width * beside,
      top: TipBar.height,
      width: SmallPhone.size.width,
      child: Padding(
        padding: const .fromLTRB(screenMargin, 16, screenMargin, 0),
        child: child,
      ),
    );
  }
}

/// The first screen with its two bars, a little smaller than on the phone: the
/// [children] are between them, and [over] covers all.
class SmallPhone extends StatelessWidget {
  const SmallPhone({
    super.key,
    required this.children,
    this.kind = ViewKind.rain,
    this.over = const [],
    this.view = RainView.now,
  });

  /// In the shape of the picture of a tip.
  static final Size size = Tip.stage * 1.12;

  /// Behind the bars: a [Positioned] for each one.
  final List<Widget> children;

  final ViewKind kind;
  final List<Widget> over;
  final RainView view;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: Stack(
          children: [
            ...children,
            TipBar(
              child: HomeBar(
                isLow: false,
                logo: (size) => AppLogo(size: size),
                onSettings: () {},
                title: KindButtons(onSelected: (_) {}, selected: kind),
              ),
            ),
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ViewBar(onSelected: (_) {}, selected: view),
            ),
            ...over,
          ],
        ),
      ),
    );
  }
}
