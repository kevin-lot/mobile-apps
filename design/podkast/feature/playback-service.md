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
- With the sleep timer at the end of the episode, the player stops.
- If not, the next queued episode plays.
- The player still says "playing" when an episode ends, and while the next
  one loads. On Android, the service then stays in the foreground with its
  wake lock.

## Examples
- Good: the screen is locked, and an episode ends. The next queued episode
  streams and plays.
- Good: a phone call pauses the episode, then the call ends. The episode
  resumes, and the next one can still load.
- Bad: the service leaves the foreground on pause. After the resume with
  the screen off, the next streamed episode fails with no network.
