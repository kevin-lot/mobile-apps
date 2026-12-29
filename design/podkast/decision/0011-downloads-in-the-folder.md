# 0011. Downloads go to the podcasts folder
- Date: 2026-12-29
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

Decision 0009 answered this, and let "Delete from phone" delete each file of
the folder. The user then deleted many files by mistake, with a finger. The
app cannot get them back: this delete of Android has no trash.

Decision 0010 then let the app delete only a file with the name of an episode
of a subscribed feed. A feed can change a title: the app did not know its own
download any more. Storage listed the files that it could not delete, and did
not tell why.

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
- The app deletes a file only when it is directly in the folder linked to a
  subscribed feed, and one of these is true:
  - the app downloaded it: the table `downloaded_files` has its path;
  - it has the name that the app gives to an episode of the feed.
- Every other file stays: a file of the user, a renamed file, the files of a
  podcast with no subscription. The user deletes them with another app.
- Storage lists only the files that the app can delete.
- An unsubscribe asks whether to keep the downloads. The kept ones become files
  of the user. A new subscription makes them downloads again.
- The scan of the folder forgets the path of a file that is gone, also when
  another app deleted it.
- A delete of one episode has an "Undo" for some seconds. The file goes after.
- `DownloadManager.deleteAll` does this check in the database, before each
  delete. A screen cannot go around it.

## Other options
- Keep the private storage, and use the folder for own files only. The
  user could not see the files, and they went with the app.
- A list of the episodes in `.podkast.json`. It could say that a file is
  there after the user deleted it.
- A list of the downloaded files in `.podkast.json`, to know the files of the
  app. The database is sufficient.
- The table only, without the names. After a new install, the app would delete
  none of its downloads.
- The size or the content of a file, to compare it with the episode. The size
  in a feed can be wrong or missing, and the content needs a new download.
- Protected files in Storage, with the reason. The page is to free up space:
  a row with no action does not help.
- A question before each delete. The user can still say yes too fast, and a
  swipe must stay fast for the downloads.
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
- A file of the user that has the exact name of an episode of the feed can go.
- After a new install with no restore, `downloaded_files` is empty. A download
  whose title changed is then a file of the user.
- To delete kept downloads in the app, the user subscribes again: the page of
  the folder has the button.
- Replaces decision 0010, with the same rules except for the delete.
- Replaces the features "Save a podcast to the device" and "Downloads
  list". Their files are deleted: git keeps them. See
  [downloads in the folder](../feature/downloads-in-folder.md) and
  [storage](../feature/storage.md).
