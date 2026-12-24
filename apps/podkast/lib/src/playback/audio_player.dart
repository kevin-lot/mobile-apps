/// The just_audio player, as the app sets it up.
library;

import 'package:just_audio/just_audio.dart';

import '../data/podcast_index_client.dart' show PodcastIndexClient;

const fastForwardInterval = Duration(seconds: 10);

/// Skip intervals, shared by the in-app controls and the system ones.
const rewindInterval = Duration(seconds: 10);

/// Makes a quiet podcast louder: a gain in dB, beyond the phone's volume.
/// Loud passages may then clip.
abstract interface class LoudnessBoost {
  /// 0: off.
  Future<void> setGain(int db);
}

/// Android's loudness enhancer, an effect on the player's audio session:
/// pass [pipeline] to [createAudioPlayer].
class AndroidLoudnessBoost implements LoudnessBoost {
  final _enhancer = AndroidLoudnessEnhancer();

  AudioPipeline get pipeline => AudioPipeline(androidAudioEffects: [_enhancer]);

  @override
  Future<void> setGain(int db) async {
    await _enhancer.setTargetGain(db.toDouble());
    await _enhancer.setEnabled(db > 0);
  }
}

/// Tests: there is no enhancer.
class NoLoudnessBoost implements LoudnessBoost {
  const NoLoudnessBoost();

  @override
  Future<void> setGain(int db) async {}
}

/// Creates the [AudioPlayer]. Its User-Agent lets hosts count Podkast in
/// their statistics; it goes to the native player, without a proxy.
AudioPlayer createAudioPlayer({
  bool handleAudioSessionActivation = true,
  bool handleInterruptions = true,
  AudioPipeline? pipeline,
}) => AudioPlayer(
  audioPipeline: pipeline,
  handleAudioSessionActivation: handleAudioSessionActivation,
  handleInterruptions: handleInterruptions,
  useProxyForRequestHeaders: false,
  userAgent: PodcastIndexClient.userAgent,
);
