# Podkast

A podcast app made with Flutter, for **Android 15** or later.

It is a personal app: it is built for my own devices only, in the internal
test of Google Play.

## Features

- Search with Podcast Index and Apple, and follow podcasts in one grid.
- Plays the audio files of a folder on the device as podcasts too.
- Downloads, a queue that goes on with the screen off, a sleep timer.
- Speed and volume boost for each podcast, and Google Cast.
- Chapters, from the feed or from the MP3 file.
- Progress saved every 5 seconds, a full backup, OPML import and export.

All the docs: [doc/DOC.md](../../doc/DOC.md) of the root.

## Install

First set up the repository: [doc/install.md](../../doc/install.md) of the root (tools and packages).
Then, from the root:

1. Build and install on an Android phone:

   ```bash
   cd apps/podkast
   ```

   ```bash
   mise run local:deploy-apk
   ```

   The task installs the APK as an update when one phone is ready, so the
   app keeps its data. Without one phone ready (none, more than one, or
   debugging not allowed), it only builds and tells why.

2. In the settings, enter your Podcast Index key (free at
   <https://api.podcastindex.org/signup>).

To measure the app on the phone (profile mode, with DevTools):

```bash
mise run local:run-profile
```

The task installs Podkast Dev: another app, beside the official Podkast of
Google Play, with its own data and a logo with "DEV".

Do not use `flutter run` on the phone: its build number is 1, so it
uninstalls the dev app and all its data. The tasks set a higher build
number.
