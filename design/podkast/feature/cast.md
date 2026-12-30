# Cast
- Date: 2026-12-07
- Status: accepted

## Context
While casting, the speaker plays, not the phone. The user must not see a
difference: the progress, the volume and the queue must work as on the
phone. `CastSync` does this. `EpisodePlayer` gives the players the state and
the commands of the episode, on the phone or on the speaker.

## Feature
- The listening progress is saved while the speaker plays: every
  `saveEvery` of listening, and on pause. The episode then resumes there on
  the phone.
- The volume keys and the system volume panel set the volume of the
  speaker.
- The connection to a speaker can take 20 seconds. During this time, a skip or a
  seek moves the phone, and the speaker goes to this position when it is ready.
  Play and pause do nothing.
- An episode that ends on the speaker is marked as played.
- The next queued episode plays on the same speaker.
- The sleep timer counts while the speaker plays, and pauses it. When it is set
  to the end of the episode, the cast ends there. The next episode waits in the
  player of the phone, in pause.
- An episode that the user marks as played leaves the speaker. The next one takes
  its place, in pause if the speaker was in pause.
- An episode that the user starts (a list, the queue, the notification) plays
  on the speaker, never on the phone at the same time. The cast ends, and the
  phone plays it, when it is a file on the phone or when the speaker refuses it.
- A cast can end from the app, from the speaker or from another phone. In each
  case, the phone gets the position of the speaker, paused.
- Casting ends when the queue is empty. It also ends when the next episode
  is a file on the phone: a file on the phone cannot be cast.

## Examples
- Good: the user casts an episode and pauses at 12:30. The user stops the
  cast. On the phone, the episode resumes at 12:30.
- Good: the next queued episode is a local file. The cast ends, and the
  local file does not play on the speaker.
- Good: during a cast, the user taps another episode in a list. The speaker
  plays it, and the first one waits in the queue at its position.
- Good: the user casts an episode at 5:00 and skips 10 seconds while the speaker
  connects. The speaker plays from 5:10.
- Bad: the user presses a volume key while casting, and the volume of the
  phone changes, not the volume of the speaker.
