/// The full player's secondary actions: speed, boost, sleep timer, up
/// next.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_ui/layout.dart';

import '../../playback/playback.dart';
import '../../playback/podcast_sound.dart';
import '../../playback/sleep_timer.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../formatting.dart';
import '../motion.dart';
import '../texts.dart';
import 'action_icons.dart';
import 'queue_screen.dart';

/// Besides 1×, which "Turn off" goes back to.
final _speeds = [
  for (final speed in const [0.8, 0.9, 1.1, 1.2, 1.3]) PlaybackSpeed(speed),
];

/// The gain boost of the podcast playing, for quiet ones: a menu of
/// [BoostLevel]. Kept for that podcast.
class BoostButton extends ConsumerWidget {
  const BoostButton({super.key, required this.playback});

  final Playback playback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boost = ref.watch(currentSoundProvider)?.boost ?? BoostLevel.off;
    return PopupMenuButton<BoostLevel>(
      borderRadius: LabelledIcon.inkRadius,
      initialValue: boost,
      itemBuilder: (_) => [
        for (final level in BoostLevel.values)
          if (level != BoostLevel.off)
            PopupMenuItem(value: level, child: Text('+${level.db} dB')),
        if (boost != BoostLevel.off)
          PopupMenuItem(
            value: BoostLevel.off,
            child: Text(context.texts.turnOff),
          ),
      ],
      onSelected: playback.setBoost,
      tooltip: context.texts.volumeBoost,
      child: LabelledIcon(
        active: boost != BoostLevel.off,
        icon: BoostIcon(level: boost),
        label: boost == BoostLevel.off
            ? context.texts.boost
            : '+${boost.db} dB',
      ),
    );
  }
}

/// An action of the full player: its icon over its label. It sinks under
/// the finger (see [Squish]). Its ink clips the animations of the icon.
class LabelledIcon extends StatelessWidget {
  const LabelledIcon({
    super.key,
    required this.icon,
    required this.label,
    this.active = false,
    this.enabled = true,
  });

  /// The least space between two inks: the row spreads them when it has room.
  static const gap = 4.0;

  /// The shape of the ink of every action, menu or not.
  static const inkRadius = cardRadius;

  /// Above the icon: the ink is larger than what the eye sees. The animations
  /// of the icon go there.
  static const inset = 10.0;

  /// Beside the label, in the ink.
  static const _side = 8.0;

  final bool active;

  /// Off: dimmed, and still under the finger, as a Material button off.
  final bool enabled;

  /// An [Icon], or an icon of action_icons.dart: it takes its colour from
  /// [active].
  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = active ? Theme.of(context).colorScheme.primary : null;
    final style = Theme.of(context).textTheme.labelMedium
        ?.copyWith(color: color);
    // At each frame of the icon's animation, only this action paints again.
    final content = RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _side, vertical: inset),
        child: IconTheme.merge(
          data: IconThemeData(color: color),
          child: Column(
            mainAxisSize: .min,
            children: [
              // A wide label already gives the animations their room.
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: actionIconMargin - _side,
                ),
                child: icon,
              ),
              const SizedBox(height: 4),
              Text(label, style: style),
            ],
          ),
        ),
      ),
    );
    // Also cuts the bounce of the squish.
    return ClipRRect(
      borderRadius: inkRadius,
      child: enabled
          ? Squish(child: content)
          : Opacity(opacity: 0.38, child: content),
    );
  }
}

/// Opens the "up next" queue, showing how many episodes wait in it.
class QueueButton extends ConsumerWidget {
  const QueueButton({super.key, required this.playback});

  final Playback playback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(upNextProvider);
    return InkWell(
      borderRadius: LabelledIcon.inkRadius,
      onTap: () => Navigator.of(context).push(QueueScreen.route(context)),
      child: Tooltip(
        message: context.texts.upNext,
        child: LabelledIcon(
          active: queue.isNotEmpty,
          icon: QueueIcon(running: queue.isNotEmpty),
          label: queue.isEmpty
              ? context.texts.upNext
              : context.texts.upNextCount(count: queue.length),
        ),
      ),
    );
  }
}

/// Sleep timer: shows the time left, and a menu to set or cancel it.
class SleepTimerButton extends ConsumerWidget {
  const SleepTimerButton({super.key});

  static const _presets = [5, 10, 15];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sleepTimer = ref.watch(sleepTimerProvider);
    final timer = ref.watch(sleepTimerStateProvider);
    final label = switch (timer) {
      null => context.texts.sleep,
      SleepTimerState(endOfEpisode: true) => context.texts.endOfEpisode,
      SleepTimerState() => formatPosition(
        ref.watch(sleepTimeLeftProvider) ?? Duration.zero,
      ),
    };
    return PopupMenuButton<int>(
      borderRadius: LabelledIcon.inkRadius,
      itemBuilder: (_) => [
        for (final minutes in _presets)
          PopupMenuItem(
            value: minutes,
            child: Text(context.texts.minutesLong(minutes: minutes)),
          ),
        PopupMenuItem(value: 0, child: Text(context.texts.endOfEpisode)),
        if (timer != null)
          PopupMenuItem(value: -1, child: Text(context.texts.turnOff)),
      ],
      // Minutes; 0 = end of episode, -1 = off.
      onSelected: (value) => switch (value) {
        -1 => sleepTimer.cancel(),
        0 => sleepTimer.startEndOfEpisode(),
        _ => sleepTimer.start(Duration(minutes: value)),
      },
      tooltip: context.texts.sleepTimer,
      child: LabelledIcon(
        active: timer != null,
        icon: SleepZs(
          running: timer != null,
          child: Icon(timer == null ? Icons.bedtime_outlined : Icons.bedtime),
        ),
        label: label,
      ),
    );
  }
}

/// The playback speed, and a menu to change it; kept for the podcast
/// playing.
class SpeedButton extends ConsumerWidget {
  const SpeedButton({super.key, required this.playback});

  final Playback playback;

  /// `1×`, `1.25×`, `0.8×`.
  static String _label(PlaybackSpeed speed) =>
      '${speed.value.toString().replaceFirst(RegExp(r'\.0$'), '')}×';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(playbackStatusProvider);
    return PopupMenuButton<PlaybackSpeed>(
      borderRadius: LabelledIcon.inkRadius,
      initialValue: status.speed,
      itemBuilder: (_) => [
        for (final speed in _speeds)
          PopupMenuItem(value: speed, child: Text(_label(speed))),
        if (status.speed != PlaybackSpeed.normal)
          PopupMenuItem(
            value: PlaybackSpeed.normal,
            child: Text(context.texts.turnOff),
          ),
      ],
      onSelected: playback.changeSpeed,
      tooltip: context.texts.playbackSpeed,
      // Like the other actions: "Speed", or the speed when it's not 1×.
      child: LabelledIcon(
        active: status.speed != PlaybackSpeed.normal,
        icon: SpeedIcon(speed: status.speed),
        label: status.speed == PlaybackSpeed.normal
            ? context.texts.speed
            : _label(status.speed),
      ),
    );
  }
}
