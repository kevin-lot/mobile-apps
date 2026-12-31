/// The icon of the headline, and how it moves.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/motion.dart';

import '../rain/hourly_forecast.dart';
import '../rain/rain_forecast.dart';
import 'rain_icons.dart';

/// What the icon tells.
enum HeadlineSign {
  /// A sun: its rays come and go.
  dryDay,

  /// A moon, with stars that come and go behind it.
  dryNight,

  /// An umbrella that opens and closes.
  rainLater,

  /// A cloud with the rain that falls from it.
  rainNow,

  /// The forecast ended, or some hours are missing. It does not move.
  unknown,
}

/// The icon of [sign]. With the animations off, it does not move.
class HeadlineIcon extends StatefulWidget {
  const HeadlineIcon({
    super.key,
    required this.level,
    required this.sign,
  });

  static const size = 36.0;

  /// The level of the rain: the color of the drops and the umbrella, then the
  /// number and the speed of the drops.
  final RainLevel level;

  final HeadlineSign sign;

  @override
  State<HeadlineIcon> createState() {
    return _HeadlineIconState();
  }
}

class _HeadlineIconState extends State<HeadlineIcon> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this);

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    final rain = levelColor(widget.level, colors);
    return switch (widget.sign) {
      HeadlineSign.dryDay => _paint(
        _SunPainter(
          _loop,
          color: switch (colors.brightness) {
            Brightness.dark => const Color(0xFFFFC83D),
            Brightness.light => const Color(0xFFF09A00),
          },
        ),
      ),
      HeadlineSign.dryNight => _paint(
        _MoonPainter(
          _loop,
          color: colors.primary,
        ),
      ),
      HeadlineSign.rainLater => _paint(_UmbrellaPainter(_loop, color: rain)),
      HeadlineSign.rainNow => _paint(
        _RainPainter(
          _loop,
          cloud: colors.outline,
          drops: dropsOf(widget.level),
          rain: rain,
        ),
      ),
      HeadlineSign.unknown => Icon(
        Icons.update,
        color: colors.primary,
        size: HeadlineIcon.size,
      ),
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(HeadlineIcon old) {
    super.didUpdateWidget(old);
    if (old.sign != widget.sign || old.level != widget.level) _follow();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  /// Starts the loop of the sign. With no loop, 0 is a clear drawing.
  void _follow() {
    final loop = loopOf(widget.sign, widget.level);
    if (loop == null || animationsOff(context)) {
      _loop.value = 0;
      return;
    }
    if (_loop.isAnimating && _loop.duration == loop) return;
    _loop
      ..duration = loop
      ..value = 0
      ..repeat();
  }

  // Only the icon paints again at each frame, not the screen.
  Widget _paint(CustomPainter painter) {
    return RepaintBoundary(
      child: CustomPaint(
        painter: painter,
        size: const Size.square(HeadlineIcon.size),
      ),
    );
  }
}

/// A small moon, and three stars behind it. Each one comes and goes at its own
/// speed.
class _MoonPainter extends CustomPainter {
  _MoonPainter(
    this.loop, {
    required this.color,
  }) : super(repaint: loop);

  /// The middle of each star, its size, and how often it goes in a loop. A
  /// whole number: they all show at the start.
  static const _stars = [
    (Offset(0.66, 0.2), 0.17, 2),
    (Offset(0.86, 0.46), 0.13, 3),
    (Offset(0.76, 0.78), 0.15, 1),
  ];

  final Color color;

  final Animation<double> loop;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    canvas.scale(size.width);
    for (final (middle, radius, times) in _stars) {
      final shown = (1 + math.cos(2 * math.pi * times * loop.value)) / 2;
      canvas.drawPath(
        _star(middle, radius * (0.4 + 0.6 * shown)),
        Paint()..color = color.withValues(alpha: shown),
      );
    }
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(
          Rect.fromCircle(
            center: const Offset(0.36, 0.52),
            radius: 0.31,
          ),
        ),
        Path()..addOval(
          Rect.fromCircle(
            center: const Offset(0.51, 0.42),
            radius: 0.27,
          ),
        ),
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) {
    return old.color != color;
  }

  /// A star of four points.
  Path _star(
    Offset middle,
    double radius,
  ) {
    final path = Path()..moveTo(middle.dx, middle.dy - radius);
    for (var i = 1; i <= 4; i++) {
      final angle = math.pi / 2 * (i - 1);
      path.quadraticBezierTo(
        middle.dx,
        middle.dy,
        middle.dx + radius * math.cos(angle),
        middle.dy + radius * math.sin(angle),
      );
    }
    return path..close();
  }
}

/// A cloud, and the drops that fall from it, one after the other.
class _RainPainter extends CustomPainter {
  _RainPainter(
    this.loop, {
    required this.cloud,
    required this.drops,
    required this.rain,
  }) : super(repaint: loop);

  final Color cloud;

  final int drops;

  final Animation<double> loop;

  final Color rain;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    canvas.scale(size.width);
    for (var i = 0; i < drops; i++) {
      final x = 0.5 + 0.64 * ((i + 0.5) / drops - 0.5);
      // Far from its neighbours in time: the drops do not fall in a line.
      final fall = (loop.value + 0.15 + 0.62 * i) % 1;
      // It starts behind the cloud, also its round end.
      final y = 0.5 + 0.45 * fall;
      // It goes away at the bottom.
      final shown = math.min(1.0, (1 - fall) * 4);
      canvas.drawLine(
        Offset(x, y - 0.12),
        Offset(x, y),
        Paint()
          ..color = rain.withValues(alpha: shown)
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 0.1,
      );
    }
    final shape = Paint()..color = cloud;
    canvas
      ..drawCircle(const Offset(0.47, 0.28), 0.22, shape)
      ..drawCircle(const Offset(0.72, 0.38), 0.17, shape)
      ..drawRRect(
        RRect.fromLTRBR(
          0.06,
          0.29,
          0.94,
          0.56,
          const Radius.circular(0.135),
        ),
        shape,
      );
  }

  @override
  bool shouldRepaint(_RainPainter old) {
    return old.cloud != cloud || old.drops != drops || old.rain != rain;
  }
}

/// A sun: its rays come out of it, then go away.
class _SunPainter extends CustomPainter {
  _SunPainter(
    this.loop, {
    required this.color,
  }) : super(repaint: loop);

  static const _rays = 8;

  /// How much of the rays shows, from 0 to 1, in the parts of the loop.
  static final _shown = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 35),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 0).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 30,
    ),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0, end: 1).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 35,
    ),
  ]);

  final Color color;

  final Animation<double> loop;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    canvas.scale(size.width);
    const middle = Offset(0.5, 0.5);
    final shown = _shown.transform(loop.value);
    canvas.drawCircle(middle, 0.24, Paint()..color = color);
    final ray = Paint()
      ..color = color.withValues(alpha: shown)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.08;
    for (var i = 0; i < _rays; i++) {
      final way = Offset.fromDirection(2 * math.pi * i / _rays);
      canvas.drawLine(
        middle + way * 0.35,
        middle + way * (0.35 + 0.11 * shown),
        ray,
      );
    }
  }

  @override
  bool shouldRepaint(_SunPainter old) {
    return old.color != color;
  }
}

/// An umbrella, its point up. It starts open, closes, then opens again.
class _UmbrellaPainter extends CustomPainter {
  _UmbrellaPainter(
    this.loop, {
    required this.color,
  }) : super(repaint: loop);

  /// How far it is open, from 0 to 1, in the parts of the loop.
  static final _open = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween(1), weight: 40),
    TweenSequenceItem(
      tween: Tween<double>(begin: 1, end: 0).chain(CurveTween(curve: Curves.easeInOut)),
      weight: 20,
    ),
    TweenSequenceItem(tween: ConstantTween(0), weight: 15),
    TweenSequenceItem(
      tween: Tween<double>(begin: 0, end: 1).chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 25,
    ),
  ]);

  final Color color;

  final Animation<double> loop;

  @override
  void paint(
    Canvas canvas,
    Size size,
  ) {
    canvas.scale(size.width);
    final open = _open.transform(loop.value);
    double part({
      required double closed,
      required double opened,
    }) {
      return closed + (opened - closed) * open;
    }

    const middle = 0.5;
    const top = 0.1;
    final half = part(closed: 0.1, opened: 0.43);
    final edge = part(closed: 0.72, opened: 0.52);
    final line = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 0.075
      ..style = PaintingStyle.stroke;
    canvas.drawPath(
      // The point, the stick, then its hook.
      Path()
        ..moveTo(middle, 0.05)
        ..lineTo(middle, 0.84)
        ..arcToPoint(
          const Offset(middle + 0.18, 0.84),
          clockwise: false,
          radius: const Radius.circular(0.09),
        ),
      line,
    );
    final canopy = Path()
      ..moveTo(middle - half, edge)
      ..cubicTo(
        middle - half,
        part(closed: 0.4, opened: 0.26),
        middle - part(closed: 0.03, opened: 0.25),
        top,
        middle,
        top,
      )
      ..cubicTo(
        middle + part(closed: 0.03, opened: 0.25),
        top,
        middle + half,
        part(closed: 0.4, opened: 0.26),
        middle + half,
        edge,
      );
    // The three curves of the edge, from the right to the left.
    final wave = 2 * half / 3;
    for (var i = 0; i < 3; i++) {
      final from = middle + half - wave * i;
      canopy.quadraticBezierTo(
        from - wave / 2,
        edge - part(closed: 0.03, opened: 0.11),
        from - wave,
        edge,
      );
    }
    canvas.drawPath(canopy..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_UmbrellaPainter old) {
    return old.color != color;
  }
}

/// The sign of a period of 24 hours: a forecast, so never the rain of now.
HeadlineSign daySign(
  DayForecast day, {
  required bool sunIsUp,
}) {
  if (day.level.isWet) return HeadlineSign.rainLater;
  // An hour that is not known is not a dry hour.
  if (!day.complete) return HeadlineSign.unknown;
  return _drySign(sunIsUp: sunIsUp);
}

/// The number of drops under the cloud: more for a stronger rain.
int dropsOf(RainLevel level) {
  return switch (level) {
    RainLevel.dry || RainLevel.light => 2,
    RainLevel.heavy => 5,
    RainLevel.moderate => 3,
  };
}

/// The time of one loop of [sign]: shorter for a stronger rain, so its drops
/// fall faster. Null when the sign does not move.
Duration? loopOf(
  HeadlineSign sign,
  RainLevel level,
) {
  return switch (sign) {
    HeadlineSign.dryDay => const Duration(seconds: 4),
    HeadlineSign.dryNight => const Duration(seconds: 6),
    HeadlineSign.rainLater => const Duration(milliseconds: 3600),
    HeadlineSign.rainNow => switch (level) {
      RainLevel.dry || RainLevel.light => const Duration(milliseconds: 1800),
      RainLevel.heavy => const Duration(milliseconds: 700),
      RainLevel.moderate => const Duration(milliseconds: 1200),
    },
    HeadlineSign.unknown => null,
  };
}

/// The sign of the next hour.
HeadlineSign summarySign(
  RainSummary summary, {
  required bool sunIsUp,
}) {
  return switch (summary) {
    ForecastEnded() => HeadlineSign.unknown,
    NoRain() => _drySign(sunIsUp: sunIsUp),
    RainNow() => HeadlineSign.rainNow,
    RainSoon() => HeadlineSign.rainLater,
  };
}

HeadlineSign _drySign({required bool sunIsUp}) {
  return sunIsUp ? HeadlineSign.dryDay : HeadlineSign.dryNight;
}
