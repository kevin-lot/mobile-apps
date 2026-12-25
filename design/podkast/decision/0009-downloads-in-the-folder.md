# 0009. Downloads go to the podcasts folder
- Date: 2026-12-16
- Status: accepted

## Context
The app had three ways to keep episodes on the phone:
- "Download" wrote a file in the private storage of the app. The user could
  not see it, and it went with the app.
- "Save to phone" copied a whole podcast into the podcasts folder. Some
  podcasts have too many episodes for this.
- The user put audio files in the folder by hand.

A file in the folder could not be deleted from the app. A saved podcast
showed two times in the grid: the online podcast, and its folder.

## Decision

### One place: the folder
- "Download" writes into the [podcasts folder](../feature/device-folder.md):
  `<folder>/<podcast title>/<yyyy-mm-dd> - <episode title>.<ext>`, with
  `cover.jpg`. Without a folder, the app asks for one first.
- The app has no private download storage any more. "Save to phone" goes:
  the multiselect of a podcast page downloads many episodes.
- The folder is the only truth for the done files: the scan reads them.
  The table `downloads` keeps only the running and the failed downloads.

### A link from a folder to its feed
- The first download into a folder writes `.podkast.json` there:
  `{"feedUrl": "…", "title": "…"}`. No list of episodes: the file can never
  say that an episode is there when it is not. The app never changes or
  deletes it.
- The link is a hint. The scan reads it; the table `folder_links` keeps it.
  When the user is subscribed to its feed, the folder and the online
  podcast are one tile. If not, the folder is a tile of its own.
- A file is an episode of the feed when its name is the name that the app
  gives to this episode.

### Delete
- "Delete from phone" deletes the file in the folder, for every podcast.

## Other options
- Keep the private storage, and use the folder for own files only. The
  user could not see the files, and they went with the app.
- A list of the episodes in `.podkast.json`. It could say that a file is
  there after the user deleted it.
- Move the old private downloads into the folder. Only one user has them:
  the user deletes them by hand before the update ("Delete all").

## Consequences
- A download is fetched into the cache of the app, then copied into the
  folder through a hidden file.
- Two folders with one `feedUrl`: the first by path is linked and gets the
  new downloads. The other is a tile of its own.
- A folder with the title of the podcast and no link to its feed stays as
  it is: the app uses `<title> (2)`.
- Two episodes with the same date and title share one file.
- A restore of a [backup](0001-backup.md) deletes no audio file: the files
  are in the folder, and the backup has no done downloads.
- Replaces the features "Save a podcast to the device" and "Downloads
  list". Their files are deleted: git keeps them. See
  [downloads in the folder](../feature/downloads-in-folder.md) and
  [storage](../feature/storage.md).
