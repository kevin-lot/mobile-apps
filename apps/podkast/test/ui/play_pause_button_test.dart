import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:podkast/src/cast/caster.dart';
import 'package:podkast/src/playback/playback.dart';
import 'package:podkast/src/playback/sleep_timer.dart';
import 'package:podkast/src/providers/services.dart';
import 'package:podkast/src/ui/player/controls.dart';
import 'package:podkast/src/ui/texts.dart';

import '../support/fakes.dart';

/// A speaker in one state.
class _Speaker extends NoCaster {
  _Speaker({
    this.castingTo,
    this.isConnecting = false,
    this.isPlaying = false,
  });

  @override
  final CastTarget? castingTo;

  @override
  final bool isConnecting;

  @override
  final bool isPlaying;
}

void main() {
  const kitchen = CastTarget(id: SpeakerId('k'), name: 'Kitchen');
  const phoneLoading = PlaybackStatus(phase: PlayerPhase.loading);
  const phoneSeeking = PlaybackStatus(
    phase: PlayerPhase.loading,
    playing: true,
    seeking: true,
  );
  const phonePlaying = PlaybackStatus(phase: PlayerPhase.ready, playing: true);

  // The spinner or the button comes from the speaker while casting, or from
  // the phone if not: each case sets the other source to the other answer.
  final cases = [
    (
      caster: _Speaker(castingTo: kitchen, isPlaying: true),
      name: 'casting, the phone loads: the speaker plays',
      spinner: false,
      status: phoneLoading,
      tooltip: 'Pause',
    ),
    (
      caster: _Speaker(isConnecting: true),
      name: 'connecting to a speaker, the phone plays: a spinner',
      spinner: true,
      status: phonePlaying,
      tooltip: null,
    ),
    (
      caster: _Speaker(),
      name: 'on the phone, it loads: a spinner',
      spinner: true,
      status: phoneLoading,
      tooltip: null,
    ),
    (
      caster: _Speaker(),
      name: 'on the phone, it buffers after a skip: Pause',
      spinner: false,
      status: phoneSeeking,
      tooltip: 'Pause',
    ),
    (
      caster: _Speaker(),
      name: 'on the phone, it plays: Pause',
      spinner: false,
      status: phonePlaying,
      tooltip: 'Pause',
    ),
  ];

  for (final c in cases) {
    for (final large in [false, true]) {
      testWidgets(
        '${c.name} (large: $large)',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                casterProvider.overrideWithValue(c.caster),
                playbackProvider.overrideWithValue(FakePlayback()..status.value = c.status),
                sleepTimerProvider.overrideWithValue(SleepTimer()),
              ],
              child: MaterialApp(
                home: Scaffold(body: PlayPauseButton(large: large)),
                localizationsDelegates: podkastTextsDelegates,
              ),
            ),
          );
          await tester.pump();

          expect(
            find.byType(CircularProgressIndicator),
            c.spinner ? findsOneWidget : findsNothing,
          );
          expect(
            find.byType(IconButton),
            c.spinner ? findsNothing : findsOne,
          );
          if (c.tooltip case final tooltip?) {
            expect(find.byTooltip(tooltip), findsOneWidget);
          }
        },
      );
    }
  }
}
