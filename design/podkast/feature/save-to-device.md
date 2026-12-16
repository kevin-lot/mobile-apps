# Save a podcast to the device
- Date: 2026-12-07
- Status: replaced by [downloads-in-folder](downloads-in-folder.md)

## Context
A podcast can go from the internet when it is over. The user makes a copy
by hand, to keep it. `PodcastArchive` does this.

## Feature
- The copy is made once. Nothing syncs with the online podcast.
- Before the save, a dialog shows the number of episodes and their size.
  When the phone has too little free space, it says so, and the button
  becomes "Save anyway".
- Without a folder, or when the app cannot open it any more, the app first asks
  for one. Then the save goes on. A refusal stops it.
- Saving again adds only the missing episodes: the names are the same each
  time.
- The layout is read back by `LocalScanner`:
  - `<folder>/<podcast title>/` holds the episodes and the cover
    (`cover.jpg`, `.png` or `.webp`);
  - each episode is `<yyyy-mm-dd> - <episode title>.<ext>`, or
    `<episode title>.<ext>` when the feed gives no date.
- When the folder refuses the cover, it stays in the covers folder of the app.
- A downloaded episode is copied.
- The other episodes are fetched into a temporary folder, then copied.
- A copy goes to a hidden file in the podcast folder, then takes its name.
  So a file cut short never gets into the folder under an episode name.
  The hidden file keeps the extension, because Android adds one to a name that
  does not match its type. The cover is copied in the same way.
- A save first deletes the hidden files that a killed save left, in the
  podcast folder and in the covers folder of the app. It keeps the files
  of the last 5 minutes: another save may still write them. A file that
  it cannot delete stays, and the save goes on.
- A title in a name is at most 100 characters. A cut never splits an
  emoji. A file name, with its date and extension, is at most 255 bytes:
  the limit of file systems. A name that fits stays the same.
- The hidden file has a short name, so a long name still fits. The name
  is a hash of the source and the target: two saves into one folder never
  share a hidden file.
- " (2)" after a long name still fits in 255 bytes: the title is cut more.
- The save holds the download service (`DownloadKeepAlive`): it goes on
  with the screen off. The notification counts the episodes left.
- The app writes with the access to the [folder](device-folder.md).
- The episodes are saved one at a time. A failed episode is counted, and
  the others go on.
- Servers limit downloads, so fetches go through a `PoliteFetcher`:
  - a pause between two fetches;
  - a busy server is tried again;
  - a server that keeps refusing is left for this save: its other episodes
    fail at once.

## Examples
- Good: the user saves a podcast, then saves it again after one new
  episode. Only the new episode is fetched.
- Good: the network stops during a fetch. No part of the file is in the
  folder, and the next save fetches it again.
- Good: the user locks the phone during a save of 200 episodes. The save
  goes on, with the "Downloading" notification.
- Bad: a server refuses all fetches, and the save tries each of its 300
  episodes before it ends.
