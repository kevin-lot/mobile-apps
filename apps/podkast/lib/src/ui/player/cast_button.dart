/// The full player’s Google Cast button and speaker picker.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../cast/caster.dart';
import '../../models/podcast_episode.dart';
import '../../playback/playback.dart';
import '../../providers/services.dart';
import '../../providers/state.dart';
import '../messages.dart';
import 'action_icons.dart';
import 'player_actions.dart';

/// Google Cast: pick a speaker, or stop. Greyed out for files on the device,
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
  Widget build(BuildContext context, WidgetRef ref) {
    final cast = ref.watch(castStateProvider);
    if (!cast.isSupported) return const SizedBox.shrink();
    final caster = ref.read(casterProvider);
    final speaker = cast.castingTo;
    final enabled = speaker != null || canCast(nowPlaying);
    return Tooltip(
      message: enabled ? 'Cast' : 'Can\u2019t cast episodes on the device',
      child: InkWell(
        borderRadius: LabelledIcon.inkRadius,
        onTap: switch (speaker) {
          final speaker? => () => _confirmStop(context, caster, speaker),
          null when enabled => () => _pickSpeaker(context, caster),
          null => null,
        },
        child: LabelledIcon(
          active: speaker != null,
          enabled: enabled,
          icon: cast.isConnecting
              ? const CastConnectingIcon()
              : Icon(speaker != null ? Icons.cast_connected : Icons.cast),
          label: speaker?.name ?? 'Cast',
        ),
      ),
    );
  }

  Future<void> _confirmStop(
    BuildContext context,
    Caster caster,
    CastTarget speaker,
  ) async {
    final stop = await showDialog<bool>(
      builder: (context) => AlertDialog(
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep casting'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Stop casting'),
          ),
        ],
        content: const Text('Stop casting and continue on this phone?'),
        title: Text('Playing on ${speaker.name}'),
      ),
      context: context,
    );
    if (stop != true) return;
    // Back on the phone, paused where the speaker was.
    final at = await caster.stopCasting();
    await playback.seek(at);
  }

  Future<void> _pickSpeaker(BuildContext context, Caster caster) async {
    await caster.startDiscovery();
    // The player closed during the start: nothing else stops the discovery.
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
                const ListTile(title: Text('Play on')),
                if (targets.isEmpty)
                  const ListTile(
                    leading: SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    subtitle: Text('On the same Wi-Fi as this phone'),
                    title: Text('Searching for speakers…'),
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
    await playback.pause();
    try {
      await caster.cast(target, nowPlaying, from);
    } on Exception catch (e) {
      debugPrint('Cast to ${target.name} failed: $e');
      if (wasPlaying) await playback.play();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).say('Couldn\u2019t play on ${target.name}');
    }
  }
}
