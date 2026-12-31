/// The full player’s Google Cast button and speaker picker.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_result/result.dart';
import 'package:shared_ui/confirm.dart';
import 'package:shared_ui/messages.dart';

import '../../cast/caster.dart';
import '../../models/podcast_episode.dart';
import '../../playback/playback.dart';
import '../../playback/sleep_timer.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../texts.dart';
import 'action_icons.dart';
import 'player_actions.dart';

/// Google Cast: pick a speaker, or stop. Greyed out for files on the phone,
/// because a speaker cannot reach them.
class CastButton extends ConsumerWidget {
  const CastButton({
    super.key,
    required this.nowPlaying,
    required this.playback,
  });

  final PodcastEpisode nowPlaying;
  final Playback playback;

  @override
  Widget build(
    BuildContext context,
    WidgetRef ref,
  ) {
    final cast = ref.watch(castStateProvider);
    final caster = ref.read(casterProvider);
    final speaker = cast.castingTo;
    final enabled = speaker != null || canCast(nowPlaying);
    return Tooltip(
      message: enabled ? context.texts.cast : context.texts.castFileOnPhone,
      child: InkWell(
        borderRadius: LabelledIcon.inkRadius,
        onTap: switch (speaker) {
          final speaker? => () => _confirmStop(context, caster, speaker),
          null when enabled => () => _pickSpeaker(
            caster: caster,
            context: context,
            sleepTimer: ref.read(sleepTimerProvider),
          ),
          null => null,
        },
        child: LabelledIcon(
          active: speaker != null,
          enabled: enabled,
          icon: cast.isConnecting
              ? const CastConnectingIcon()
              : Icon(speaker != null ? Icons.cast_connected : Icons.cast),
          label: speaker?.name ?? context.texts.cast,
        ),
      ),
    );
  }

  Future<void> _confirmStop(
    BuildContext context,
    Caster caster,
    CastTarget speaker,
  ) async {
    final stop = await confirm(
      context,
      action: context.texts.castStop,
      cancel: context.texts.castKeep,
      text: context.texts.castContinueHere,
      title: context.texts.castPlayingOn(speaker: speaker.name),
    );
    // Back on the phone, paused where the speaker was.
    if (stop) await caster.stopCasting();
  }

  Future<void> _pickSpeaker({
    required Caster caster,
    required BuildContext context,
    required SleepTimer sleepTimer,
  }) async {
    await caster.startDiscovery();
    // The player closed during the start: only this stops the discovery.
    if (!context.mounted) return caster.stopDiscovery();
    final target = await showModalBottomSheet<CastTarget>(
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final targets = ref.watch(castStateProvider).targets;
          return SafeArea(
            child: Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                ListTile(title: Text(context.texts.castPlayOn)),
                if (targets.isEmpty)
                  ListTile(
                    leading: const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    subtitle: Text(context.texts.castSameWifi),
                    title: Text(context.texts.castSearching),
                  ),
                for (final target in targets)
                  ListTile(
                    leading: const Icon(Icons.speaker),
                    onTap: () => Navigator.of(context).pop(target),
                    subtitle: switch (target.model) {
                      final model? => Text(model),
                      null => null,
                    },
                    title: Text(target.name),
                  ),
              ],
            ),
          );
        },
      ),
      context: context,
      showDragHandle: true,
    );
    await caster.stopDiscovery();
    if (target == null) return;
    // Hand over: the phone pauses, the speaker starts where we were.
    final from = playback.position.value;
    final wasPlaying = playback.status.value.playing;
    sleepTimer.release();
    await playback.pause();
    if (await caster.cast(target, nowPlaying, from) case Err(:final failure)) {
      debugPrint('Cast to ${target.name} failed: $failure');
      if (wasPlaying && !sleepTimer.isStopped) await playback.play();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).say(context.texts.castFailed(speaker: target.name));
      return;
    }
    // During the connection, the timer can stop the playback, and the user can
    // start another episode.
    if (sleepTimer.isStopped || playback.nowPlaying.value != nowPlaying) return;
    await caster.play();
  }
}
