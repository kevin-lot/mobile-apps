# 0008. Back on the first screen keeps the app in the background
- Date: 2026-12-15
- Status: accepted

## Context
On a Back from the first page, Flutter gives Back to Android, and Android
closes the screen (`finish`). The cause is predictive back, the default for an
app that targets Android 16.
`audio_service` then destroys its engine when nothing plays
([decision 0007](0007-folder-plugin.md)). All the Dart work stopped with it:
the downloads in progress, and the save of a podcast. Their notification
"Downloading" stayed, because the service had no engine to stop it.

On the emulator (Android 17), a Back from Library closed the screen and the
next start made a new engine, also for an app opened from the launcher.

## Decision
- `MainActivity` registers an `OnBackInvokedCallback` before Flutter does. It
  sends the task to the background (`moveTaskToBack`) and does not close the
  screen. The engine stays, with its downloads.
- Flutter registers its own callback while a page can go back. It is more
  recent, so it has Back first. When Flutter gives Back to Android, the
  callback of `MainActivity` has it.
- `DownloadManager.load` stops `DownloadService` at the start of an engine:
  Android can still close the screen, for example with little memory, and an
  old service must not stay.
- An engine with no screen calls this too. So the channel `podkast/downloads`
  and `DownloadService` move to a plugin, `apps/podkast/plugins/download_service`,
  as the folder did in [decision 0007](0007-folder-plugin.md).

## Other options
- Override `popSystemNavigator`: Flutter does not call it when Android has
  Back (predictive back). Tried on the emulator: Back still closed the screen.
- `android:enableOnBackInvokedCallback="false"`: Flutter then calls
  `popSystemNavigator`, but the app loses predictive back.
- Keep the engine for ever in `audio_service`: it has no option for this, and
  the app would keep its memory after the user left it.
- Downloads by Android (`DownloadManager` of the system, WorkManager): they go
  on without an engine, but they cannot write in the folder of the app, and
  the progress and the cancel need a new design.
- A second engine for the downloads: no state is shared, and the database
  opens two times.

## Consequences
- A Back from Library is like Home: the app opens again on the same screen.
  Android shows no animation of a return to Home on this Back.
- Work in Dart that must go on without a screen keeps the screen open, or the
  playback runs. If not, it can stop: it must recover at the next start.
