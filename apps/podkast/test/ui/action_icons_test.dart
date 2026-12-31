import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/playback/podcast_sound.dart';
import 'package:podkast/src/ui/motion.dart';
import 'package:podkast/src/ui/player/action_icons.dart';
import 'package:podkast/src/ui/player/player_actions.dart';

/// The loop of an action, one [period] long.
extension type const _Animation._(
  ({Widget icon, String painter, Duration period}) _value,
) {
  const _Animation({
    required Widget icon,
    required String painter,
    required Duration period,
  }) : this._((icon: icon, painter: painter, period: period));

  Widget get icon {
    return _value.icon;
  }

  /// The key of the painter.
  String get painter {
    return _value.painter;
  }

  Duration get period {
    return _value.period;
  }
}

/// Keeps the bounds of what a painter draws, with the width of the strokes.
class _BoundsCanvas implements Canvas {
  final bounds = <Rect>[];

  double _scale = 1;

  @override
  void drawArc(
    Rect rect,
    double startAngle,
    double sweepAngle,
    bool useCenter,
    Paint paint,
  ) {
    _add(rect, paint);
  }

  @override
  void drawCircle(
    Offset c,
    double radius,
    Paint paint,
  ) {
    _add(
      Rect.fromCircle(center: c, radius: radius),
      paint,
    );
  }

  @override
  void drawLine(
    Offset p1,
    Offset p2,
    Paint paint,
  ) {
    _add(Rect.fromPoints(p1, p2), paint);
  }

  @override
  void drawPath(
    Path path,
    Paint paint,
  ) {
    _add(path.getBounds(), paint);
  }

  @override
  void drawRect(
    Rect rect,
    Paint paint,
  ) {
    _add(rect, paint);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    return null;
  }

  @override
  void scale(
    double sx, [
    double? sy,
  ]) {
    _scale *= sx;
  }

  void _add(
    Rect rect,
    Paint paint,
  ) {
    bounds.add(
      Rect.fromLTRB(
        rect.left * _scale,
        rect.top * _scale,
        rect.right * _scale,
        rect.bottom * _scale,
      ).inflate(paint.strokeWidth * _scale / 2),
    );
  }
}

void main() {
  Widget host(
    Widget icon, {
    bool reduceMotion = false,
  }) {
    return MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Center(child: icon),
      ),
    );
  }

  testWidgets(
    'a disabled action is dimmed and does not sink',
    (tester) async {
      await tester.pumpWidget(
        host(
          const LabelledIcon(
            enabled: false,
            icon: Icon(Icons.cast),
            label: 'Cast',
          ),
        ),
      );
      expect(find.byType(Squish), findsNothing);
      expect(
        tester.widget<Opacity>(find.byType(Opacity)).opacity,
        0.38,
      );

      await tester.pumpWidget(
        host(
          const LabelledIcon(
            icon: Icon(Icons.cast),
            label: 'Cast',
          ),
        ),
      );
      expect(find.byType(Squish), findsOneWidget);
      expect(find.byType(Opacity), findsNothing);
    },
  );

  testWidgets(
    'the ink of an action clips its animations and its squish',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          LabelledIcon(
            icon: SpeedIcon(speed: PlaybackSpeed(1.2)),
            label: '1.2×',
          ),
        ),
      );
      final clip = find.descendant(
        matching: find.byType(ClipRRect),
        of: find.byType(LabelledIcon),
      );
      expect(
        tester.widget<ClipRRect>(clip).borderRadius,
        LabelledIcon.inkRadius,
      );
      expect(
        find.descendant(matching: find.byType(Squish), of: clip),
        findsOneWidget,
      );
      // The wind goes from one edge of the ink to the other.
      expect(
        tester.getRect(find.byKey(const ValueKey('speed-wind'))).width,
        24 + 2 * actionIconMargin,
      );
      expect(
        tester.getSize(find.byType(LabelledIcon)).width,
        greaterThanOrEqualTo(24 + 2 * actionIconMargin),
      );
    },
  );

  testWidgets(
    'a finger on the blank corner of the ink sinks the action',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const LabelledIcon(
            icon: Icon(Icons.speed),
            label: 'Speed',
          ),
        ),
      );
      final finger = await tester.startGesture(tester.getTopLeft(find.byType(LabelledIcon)) + const Offset(1, 1));
      await tester.pump(kPressTimeout);
      await tester.pumpAndSettle();
      final transform = tester.widget<Transform>(
        find.descendant(
          matching: find.byType(Transform),
          of: find.byType(Squish),
        ),
      );
      // The x scale: the matrix keeps z at 1.
      expect(
        transform.transform.storage[0],
        closeTo(Squish.pressed, 0.001),
      );
      await finger.up();
    },
  );

  testWidgets(
    'each animation stays in the ink of its action, at any frame',
    (
      tester,
    ) async {
      final animations = [
        const _Animation(
          icon: BoostIcon(level: BoostLevel.strong),
          painter: 'boost-waves',
          period: BoostIcon.period,
        ),
        const _Animation(
          icon: CastConnectingIcon(),
          painter: 'cast-connecting',
          period: CastConnectingIcon.period,
        ),
        const _Animation(
          icon: QueueIcon(running: true),
          painter: 'queue-icon',
          period: QueueIcon.period,
        ),
        const _Animation(
          icon: SleepZs(
            running: true,
            child: Icon(Icons.bedtime),
          ),
          painter: 'sleep-zs',
          period: SleepZs.period,
        ),
        _Animation(
          icon: SpeedIcon(speed: PlaybackSpeed(1.3)),
          painter: 'speed-wind',
          period: SpeedIcon.period,
        ),
      ];
      for (final _Animation(:icon, painter: key, :period) in animations) {
        // No label: the narrowest ink.
        await tester.pumpWidget(
          host(
            LabelledIcon(icon: icon, label: ''),
          ),
        );
        final ink = RRect.fromRectAndRadius(
          tester.getRect(find.byType(LabelledIcon)),
          LabelledIcon.inkRadius.topLeft,
        ).inflate(0.01);
        final paint = find.byKey(ValueKey(key));
        final widget = tester.widget<CustomPaint>(paint);
        final painter = widget.foregroundPainter ?? widget.painter ?? fail('$key paints nothing');
        final box = tester.getRect(paint);
        for (var step = 0; step < 40; step++) {
          await tester.pump(period ~/ 40);
          final canvas = _BoundsCanvas();
          painter.paint(canvas, box.size);
          for (final drawn in canvas.bounds.map((r) => r.shift(box.topLeft))) {
            for (final corner in [
              drawn.topLeft,
              drawn.topRight,
              drawn.bottomLeft,
              drawn.bottomRight,
            ]) {
              expect(
                ink.contains(corner),
                isTrue,
                reason: '$key, step $step: $corner is out of $ink',
              );
            }
          }
        }
      }
    },
  );

  testWidgets(
    'the boost: still when off, waves while on',
    (tester) async {
      await tester.pumpWidget(
        host(
          const BoostIcon(level: BoostLevel.off),
        ),
      );
      expect(
        find.byIcon(Icons.volume_up_outlined),
        findsOneWidget,
      );
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(
        host(
          const BoostIcon(
            level: BoostLevel.medium,
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('boost-waves')),
        findsOneWidget,
      );
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets(
    'Cast: the waves move while it connects',
    (tester) async {
      await tester.pumpWidget(host(const CastConnectingIcon()));
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets(
    'Up next: moves only while episodes wait',
    (tester) async {
      await tester.pumpWidget(host(const QueueIcon(running: false)));
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(host(const QueueIcon(running: true)));
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets(
    'the speed: still at 1×, wind without end otherwise',
    (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const SpeedIcon(
            speed: PlaybackSpeed.normal,
          ),
        ),
      );
      expect(
        find.byKey(const ValueKey('speed-wind')),
        findsNothing,
      );
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(
        host(
          SpeedIcon(speed: PlaybackSpeed(1.2)),
        ),
      );
      expect(
        find.byKey(const ValueKey('speed-wind')),
        findsOneWidget,
      );
      // Still blowing long after the change.
      await tester.pump(const Duration(seconds: 10));
      expect(tester.hasRunningAnimations, isTrue);

      // Slower than 1× blows too.
      await tester.pumpWidget(
        host(
          SpeedIcon(speed: PlaybackSpeed(0.8)),
        ),
      );
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets(
    'the sleep timer: "z" only while it runs',
    (tester) async {
      await tester.pumpWidget(
        host(
          const SleepZs(
            running: false,
            child: Icon(Icons.bedtime_outlined),
          ),
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);

      await tester.pumpWidget(
        host(
          const SleepZs(
            running: true,
            child: Icon(Icons.bedtime),
          ),
        ),
      );
      expect(tester.hasRunningAnimations, isTrue);
    },
  );

  testWidgets(
    'without animations, all are still',
    (tester) async {
      await tester.pumpWidget(
        host(
          Row(
            children: [
              const BoostIcon(level: BoostLevel.strong),
              const CastConnectingIcon(),
              const QueueIcon(running: true),
              const SleepZs(
                running: true,
                child: Icon(Icons.bedtime),
              ),
              SpeedIcon(speed: PlaybackSpeed(1.3)),
            ],
          ),
          reduceMotion: true,
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);
    },
  );
}
