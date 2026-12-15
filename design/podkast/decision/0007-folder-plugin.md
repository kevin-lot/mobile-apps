# 0007. The channel of the folder is a Flutter plugin
- Date: 2026-12-15
- Status: accepted

## Context
`PodkastApplication.onCreate` added `FolderPlugin`, the channel
`podkast/folder`, to the engine of `audio_service`, one time for each process.

`audio_service` destroys its engine when the screen closes and nothing plays:
for example, a Back from the app. The next screen, or the playback service,
makes a new engine and runs `main()` again. This engine had no `FolderPlugin`.
Each call to the folder failed with `MissingPluginException`, and `init` of
`LocalLibrary` stopped at `hasAccess`. Library showed no local podcast and no
card, a pull did not help, and only a new process fixed it. Reproduced on the
emulator: pick a folder, Back, open the app again.

## Decision

### A plugin package
- The Kotlin code of the folder (`FolderPlugin`, `PodcastsFolder`) is a Flutter
  plugin: `apps/podkast/plugins/podcasts_folder`, Android only.
- Flutter adds the plugins of the app to each engine that it makes. So each
  engine has the channel, also the new one of `audio_service`.
- No `Application` class.

### Place
- The plugin is in the folder of Podkast, not in `packages/`: only Podkast
  uses it ([decision 0001](../../decision/0001-monorepo.md)).
- It is a member of the pub workspace.

### What stays in the app
- The folder picker needs the screen: its channel stays in `MainActivity`.

## Other options
- Add `FolderPlugin` in `MainActivity` and in a subclass of `AudioService`:
  two places to keep the same, and a third way to make an engine would break
  it again.
- Keep the engine for ever: the app would keep its memory after the user left
  it.
- Run `init` again after a `MissingPluginException`: it hides the cause, and
  the calls of the folder still fail.

## Consequences
- A channel that the playback can use without a screen goes in a plugin
  package, not in `MainActivity` or in an `Application` class.
- The plugin has no Dart code: `AndroidFolderAccess` in the app calls it.
