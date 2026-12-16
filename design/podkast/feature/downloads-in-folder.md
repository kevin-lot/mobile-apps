# Downloads in the folder
- Date: 2026-12-16
- Status: accepted

## Context
The downloaded episodes go into the podcasts folder, where the user sees
them and keeps them after a new install
([decision 0009](../decision/0009-downloads-in-the-folder.md)).
`DownloadManager` does this, with `LocalLibrary` for the folder.

## Feature

### Download
- "Download" in the menu of an episode, or in the selection bar of a podcast
  page, for many episodes. No button downloads a whole podcast.
- Without a folder, or when the app cannot open it any more, the app first
  asks for one. A refusal stops the download.
- When the phone has too little free space, a dialog says so first.
- The file is fetched into the cache of the app (`<name>.part`), then copied
  into the folder through a hidden file, then takes its name. A file cut
  short never gets into the folder under an episode name.
- The name of the file is `<yyyy-mm-dd> - <episode title>.<ext>`, or
  `<episode title>.<ext>` without a date. A title is at most 100 characters,
  and a name at most 255 bytes.
- A file of the same name is replaced.
- The cover goes once into the podcast folder as `cover.jpg` (or `.png`,
  `.webp`). A failure is fine: embedded covers show.

### The folder of a podcast
| Case | Folder |
|---|---|
| A folder has `.podkast.json` with the feed | This folder; the first by path when there are two |
| `<title>/` does not exist | `<title>/`, with a new `.podkast.json` |
| `<title>/` exists without this feed in `.podkast.json` | `<title> (2)/`, then `(3)` |

### One tile
| Scan | Grid |
|---|---|
| `.podkast.json` and the feed is subscribed | One tile: the online podcast, with the folder mark |
| `.podkast.json` and the feed is not subscribed | The folder is a tile of its own |
| No `.podkast.json`, or one that does not read | The folder is a tile of its own |
| The folder has no audio file | No tile; the folder and its link stay |

- In the page of a linked podcast, an episode that has a file has the done
  badge, and plays from the file.
- A file that is not an episode of the feed (renamed, or gone from the feed)
  shows at the end of the page, as an episode of the phone. It plays and
  deletes, without the progress of the feed episode.
- Unsubscribe writes nothing in the folder: the files stay, and the folder
  comes back as a tile of its own.

### Running and failed downloads
- The table `downloads` keeps only them. When the file is in the folder, the
  row goes.

| Case | What the app does |
|---|---|
| The app was killed during a download | At the start, the download begins again from zero |
| A row and the file in the folder | The file wins: the row goes, with no download |
| A hidden file of a killed copy | The next download into this folder deletes it after 5 minutes |
| Failed | A red badge, until "Retry download" or a swipe in Storage |

### Delete
- "Delete from phone" in the menu of an episode that has a file: the file in
  the folder goes. For every podcast: linked or not.
- "Delete" in the selection bar of a podcast page, after a confirmation.
- A running download is cancelled; a failed one is forgotten.

## Examples
- Good: the user downloads 3 episodes of a podcast of 300. The folder gets 3
  files and `.podkast.json`; the grid shows one tile with the folder mark.
- Good: the user unsubscribes. The 3 files stay, in a tile of their own.
- Good: the user renames the folder to `Dart`. The link stays.
- Bad: the grid shows the podcast two times, online and in the folder.
