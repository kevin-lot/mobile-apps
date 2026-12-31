# Playback service
- Date: 2026-12-07
- Status: accepted

## Context
Android stops the network of an app in the background, and it refuses to
start a foreground service from the background. The queue must go on with
the screen off or locked. `PodkastAudioHandler` does this.

## Feature

### Pause
- The service stays in the foreground while paused.
- Without it, the app has no network after a pause with the screen off.
  Then the next streamed episode cannot load.
- A pause from the sound of another app (audio focus), then the resume,
  would cause this.
- After a long pause (`stopAfterPause`), `stop()` leaves the foreground.
- A pause during the load of an episode stays: the episode loads, and it does
  not play.

### Seek
- After a seek (±10 s, the seek bar, a chapter), Android says "buffering" for
  a short time, also for a downloaded file.
- The status then has `seeking`, and `isLoading` is false: the play/pause
  button stays and works. A spinner would blink at each skip.
- The system still gets "buffering", so its position does not go on.
- A skip to the end: Android never finishes this seek. The next episode forgets
  it, and its load shows the spinner.
- A load of an episode, or a wait for data with no seek, shows the spinner.

### End of an episode
- The episode is marked played.
- With nothing queued, the player empties. The episode starts from the
  beginning when it plays again.
- The next queued episode plays, or waits in pause after a stop of the sleep
  timer.
- The player still says "playing" when an episode ends, and while the next
  one loads. On Android, the service then stays in the foreground with its
  wake lock.

### Sleep timer
- `SleepTimer` stops the playback after 5, 10 or 15 minutes, or at the end of
  the first episode that ends.
- The minutes are an hourglass, a `Timer.periodic` of Dart. A pause, a seek, the
  speed, the queue and an empty player change nothing. A second that comes late
  counts.
- Stopped means: a pause, on the phone or on a Cast speaker. Then no episode
  follows another one until the user plays. The end of a phone call does not
  start the episode again.
- At the end of an episode, the phone (`PodkastAudioHandler`) and the speaker
  (`CastSync`) ask it `stopsAtEnd`. When it stopped, the next episode takes its
  place in the player, in pause.

## Examples
- Good: the screen is locked, and an episode ends. The next queued episode
  streams and plays.
- Good: a phone call pauses the episode, then the call ends. The episode
  resumes, and the next one can still load.
- Bad: the service leaves the foreground on pause. After the resume with
  the screen off, the next streamed episode fails with no network.
