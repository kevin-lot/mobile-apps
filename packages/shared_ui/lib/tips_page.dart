/// The gestures of an app, one page for each: see [TipsPage].
library;

import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'motion.dart';
import 'texts.dart';

/// A time of the animation of a tip, in seconds from its start.
extension type const TipTime(double seconds) {
  /// The ring of a long press that starts [from] this time: it fills, stays a
  /// moment, then goes away.
  double hold({required double from}) {
    return isBetween(from: from, to: from + 0.9) ? progress(from: from, to: from + 0.7) : 0;
  }

  bool isBetween({
    required double from,
    required double to,
  }) {
    return seconds >= from && seconds < to;
  }

  /// From 0 at [from] to 1 at [to]: slow, fast, then slow.
  double progress({
    required double from,
    required double to,
  }) {
    return Curves.easeInOutCubic.transform(
      ((seconds - from) / (to - from)).clamp(0, 1),
    );
  }

  /// 1 between [from] and [to], and 0 out of them, with a [fade] at each end.
  double visible({
    required double from,
    required double to,
    double fade = 0.3,
  }) {
    return progress(from: from, to: from + fade) * (1 - progress(from: to - fade, to: to));
  }
}

/// One gesture of an app: its animation, then what it does.
@immutable
class Tip {
  const Tip({
    required this.builder,
    required this.duration,
    required this.still,
    required this.text,
    required this.title,
    this.isFramed = true,
  });

  /// The space of the animation: a small phone.
  static const stage = Size(360, 408);

  /// The picture at a time of the animation, in a [Stack] of [stage].
  final Widget Function(TipTime time) builder;

  /// The animation starts again after it.
  final Duration duration;

  /// In one [TipFrame]. If not, [builder] draws its frames: one for each view.
  final bool isFramed;

  /// The picture without animations: the one that shows the most.
  final TipTime still;

  final String text;
  final String title;
}

/// The finger of a tip, over what it touches. A ring fills around it during a
/// long press.
class TipFinger extends StatelessWidget {
  const TipFinger({
    super.key,
    required this.at,
    required this.down,
    this.hold = 0,
  });

  static const _size = 48.0;

  /// Its center.
  final Offset at;

  /// From 0, away, to 1, on the screen.
  final double down;

  /// The part of the long press that is done, from 0 to 1.
  final double hold;

  @override
  Widget build(BuildContext context) {
    final color = ColorScheme.of(context).inverseSurface;
    return Positioned.fromRect(
      rect: .fromCircle(center: at, radius: _size / 2),
      child: Opacity(
        opacity: down,
        child: Transform.scale(
          scale: 1.25 - 0.25 * down,
          child: Stack(
            alignment: .center,
            children: [
              Container(
                decoration: BoxDecoration(
                  border: .all(color: color, width: 1.5),
                  color: color.withValues(alpha: 0.55),
                  shape: .circle,
                ),
                height: 30,
                width: 30,
              ),
              if (hold > 0)
                SizedBox.square(
                  dimension: _size - 4,
                  child: CircularProgressIndicator(color: color, value: hold),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The screen of a small phone in the picture of a tip.
class TipFrame extends StatelessWidget {
  const TipFrame({
    super.key,
    required this.child,
  });

  static const _radius = BorderRadius.all(Radius.circular(28));

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: .antiAlias,
      decoration: BoxDecoration(
        borderRadius: _radius,
        color: Theme.of(context).scaffoldBackgroundColor,
      ),
      foregroundDecoration: BoxDecoration(
        border: .all(color: ColorScheme.of(context).outlineVariant),
        borderRadius: _radius,
      ),
      child: child,
    );
  }
}

/// The [tips] of an app: a swipe to the side shows the next one.
class TipsPage extends StatefulWidget {
  const TipsPage({
    super.key,
    required this.tips,
  });

  final List<Tip> tips;

  @override
  State<TipsPage> createState() {
    return _TipsPageState();
  }
}

/// The line of the settings that opens the tips of [app].
class TipsTile extends StatelessWidget {
  const TipsTile({
    super.key,
    required this.app,
    required this.route,
  });

  final String app;

  final Route<void> Function() route;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const Icon(Icons.lightbulb_outline),
      onTap: () => Navigator.of(context).push(route()),
      subtitle: Text(context.sharedTexts.tipsText(app: app)),
      title: Text(context.sharedTexts.tips),
    );
  }
}

/// The place of the user in the pages.
class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.current,
  });

  static const _size = 8.0;

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return Row(
      mainAxisAlignment: .center,
      spacing: _size,
      children: [
        for (var place = 0; place < count; place++)
          AnimatedContainer(
            decoration: BoxDecoration(
              borderRadius: .circular(_size / 2),
              color: place == current ? colors.primary : colors.outlineVariant,
            ),
            duration: motionDuration(
              context,
              const Duration(milliseconds: 250),
            ),
            height: _size,
            width: place == current ? 3 * _size : _size,
          ),
      ],
    );
  }
}

/// The animation of [tip]. It starts when its page comes, and does nothing
/// under a finger.
class _TipAnimation extends StatefulWidget {
  const _TipAnimation(this.tip);

  final Tip tip;

  @override
  State<_TipAnimation> createState() {
    return _TipAnimationState();
  }
}

class _TipAnimationState extends State<_TipAnimation> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    duration: widget.tip.duration,
    vsync: this,
  );

  double get _seconds {
    return widget.tip.duration.inMilliseconds / Duration.millisecondsPerSecond;
  }

  @override
  Widget build(BuildContext context) {
    final still = animationsOff(context);
    final pictures = AnimatedBuilder(
      animation: _clock,
      builder: (_, _) => still ? _picture(widget.tip.still) : _moving(),
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        child: FittedBox(
          fit: .scaleDown,
          child: SizedBox.fromSize(
            size: Tip.stage,
            child: MediaQuery(
              // A picture of a phone: the bars and the font size of the real
              // one are not for it.
              data: MediaQuery.of(context).copyWith(
                padding: .zero,
                size: Tip.stage,
                textScaler: .noScaling,
                viewPadding: .zero,
              ),
              child: widget.tip.isFramed ? TipFrame(child: pictures) : pictures,
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (animationsOff(context)) return _clock.stop();
    if (!_clock.isAnimating) _clock.repeat();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  /// The picture of now: it fades between its end and its start.
  Widget _moving() {
    final time = TipTime(_clock.value * _seconds);
    return Opacity(
      opacity: time.visible(from: 0, to: _seconds),
      child: _picture(time),
    );
  }

  Widget _picture(TipTime time) {
    return Material(
      type: .transparency,
      child: widget.tip.builder(time),
    );
  }
}

class _TipsPageState extends State<TipsPage> {
  var _current = 0;

  @override
  Widget build(BuildContext context) {
    final tips = widget.tips;
    return Scaffold(
      appBar: AppBar(title: Text(context.sharedTexts.tips)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                itemBuilder: (_, place) => _TipView(tips[place]),
                itemCount: tips.length,
                onPageChanged: (place) => setState(() => _current = place),
              ),
            ),
            Padding(
              padding: const .all(screenMargin),
              child: _Dots(count: tips.length, current: _current),
            ),
          ],
        ),
      ),
    );
  }
}

/// The animation of [tip] over its words, or beside them on a phone on its
/// side.
class _TipView extends StatelessWidget {
  const _TipView(this.tip);

  /// The part of the height for the animation. Words with no room scroll.
  static const _picturePart = 0.6;

  final Tip tip;

  @override
  Widget build(BuildContext context) {
    final fonts = TextTheme.of(context);
    final words = Column(
      mainAxisSize: .min,
      spacing: 8,
      children: [
        Text(
          tip.title,
          style: fonts.titleLarge,
          textAlign: .center,
        ),
        Text(
          tip.text,
          style: fonts.bodyLarge?.copyWith(color: ColorScheme.of(context).onSurfaceVariant),
          textAlign: .center,
        ),
      ],
    );
    final animation = _TipAnimation(tip);
    return Padding(
      padding: const .symmetric(horizontal: 24),
      child: isLandscape(context)
          ? Row(
              spacing: 24,
              children: [
                Expanded(child: Center(child: animation)),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(child: words),
                  ),
                ),
              ],
            )
          : LayoutBuilder(
              builder: (_, page) => SingleChildScrollView(
                child: Column(
                  spacing: 24,
                  children: [
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: page.maxHeight * _picturePart),
                      child: animation,
                    ),
                    words,
                  ],
                ),
              ),
            ),
    );
  }
}
