# Notifications (Android)

Status: decided on 2026-12-03.

## Android rules

An app puts each notification in a **channel**. Each channel has an
importance. The user sees the channels in *Settings → Apps → Podkast →
Notifications*.

| Importance | Sound | Status bar icon | Notification shade | Lock screen | Banner on top of the screen |
|---|---|---|---|---|---|
| MIN (1) | no | no | bottom, folded | no | no |
| LOW (2) | no | yes | "Silent" section | only if "show silent notifications" is on | no |
| DEFAULT (3) | yes, unless the channel has no sound | yes | "Notifications" section | yes | no |
| HIGH (4) | yes | yes | yes | yes | yes |
| MAX (5) | yes | yes | yes | yes | yes, also in full screen |

- The app sets the importance one time only, when it creates the channel.
  After that, the user controls it: the app can lower it but cannot raise
  it. Only a new channel id, or an uninstall, applies a higher importance.
- An uninstall deletes all the channels, with the data of the app.
- An app needs the `POST_NOTIFICATIONS` permission, asked at run time.
  Without it, its notifications do not show at all, at all importances. A
  foreground service still runs: its notification shows only in the
  system's list of active apps.
- A media notification (a player with a media session) does not follow
  this table. Android shows it in the media player area: at the top of the
  shade and on the lock screen, at all importances. The user can hide
  media on the lock screen in the system settings.

## The channels of Podkast

| Channel | Id | Importance | Made by | Notification |
|---|---|---|---|---|
| Downloads | `me.kevinlot.podkast.downloads` | DEFAULT, no sound, no vibration | `DownloadService.kt` | "Downloading N episodes", in the language of the app, while downloads run |
| Playback | `me.kevinlot.podkast.playback` | LOW | audio_service (`audio_handler.dart`) | The player: title, play and pause, progress |

Podkast sends no other notification: not for new episodes, not for errors.

## Decisions

### Downloads: DEFAULT, with no sound

- **Problem**: the user did not see the "Downloading" notification, but
  the downloads went on with the screen off. We first thought that LOW
  hid it on the lock screen. The real cause was the permission (see
  below): on this phone, silent notifications show on the lock screen.
- **Decision**: DEFAULT importance, with no sound and no vibration. The
  notification shows in the "Notifications" section, on the lock screen
  (whatever the "show silent notifications" setting) and in the status
  bar, with no banner. It shows at once (`FOREGROUND_SERVICE_IMMEDIATE`):
  without it, Android waits up to 10 s, and short downloads show no
  notification. Its text is public on the lock screen: it says nothing
  private.
- **Not chosen**:
  - HIGH: a banner at each download is too much.
  - A new channel id: the id stays the same, and the phone gets the new
    importance with an uninstall and a new install.
- **Consequence**: a phone that had the LOW channel keeps it until the app
  is uninstalled. Make a backup in the settings first: an uninstall deletes
  the database. The audio files stay in the podcasts folder.

### The notification permission: asked at the first download

- **Problem**: Podkast did not ask for `POST_NOTIFICATIONS`, so Android
  13+ hid the "Downloading" notification. The player was not affected: a
  media notification does not need the permission.
- **Decision**: the manifest declares the permission, and the first
  download asks for it (`AndroidDownloadKeepAlive`), one time for each
  start of the app. The download does not wait for the answer. A refusal
  changes nothing for the downloads.
- **Not chosen**: asking at the first start of the app, before the user
  knows why.

### Playback: LOW

- A media notification shows on the lock screen at all importances. LOW
  makes no sound when the notification changes (each play or pause).

### Two channels, not one

- One channel for each kind of notification, as Android recommends: the
  user can hide the downloads and keep the player.
- One shared channel would have to be LOW (the downloads hidden again) or
  DEFAULT (the player channel louder, and named "Playback" for both).
