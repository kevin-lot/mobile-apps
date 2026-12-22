# Downloads in the background
- Date: 2026-12-07
- Status: accepted

## Context
Android 15 cuts the network of an app in the background, for example when
the screen is off. Without a foreground service, the downloads fail.
`DownloadService` and `DownloadKeepAlive` do this.

## Feature
- The downloads run in Dart (`DownloadManager`).
- The Android service only shows "Downloading 3 episodes", and keeps the
  app in the foreground.
- Dart starts and stops the service (`DownloadKeepAlive`).
- Android kills an app that stops a service before its `startForeground`. When
  the downloads end before Android delivers the start, the service stops itself
  just after.
- The downloads run in the engine of `audio_service`. Back on the first screen
  sends the app to the background and keeps this engine
  ([decision 0008](../decision/0008-back-keeps-the-app.md)).
- At its start, an engine stops the service: a service that an engine held
  before it went shows downloads that no longer run.
- A new count of a running service only updates its notification: Android
  can refuse a new start from the background.
- [Notifications](../notifications.md) gives the channel of this
  notification, and the permission.

## Examples
- Good: the user starts 3 downloads and locks the screen. The downloads
  end, and the notification goes.
- Bad: the user locks the screen, and the downloads fail with a network
  error.
