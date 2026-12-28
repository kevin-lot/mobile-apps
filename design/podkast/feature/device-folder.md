# Device folder
- Date: 2026-12-07
- Status: accepted

## Context
The user keeps audio files in a folder of the phone. The app shows them as
podcasts, in the same screens as the online podcasts. `LocalLibrary` and
`LocalScanner` do this.

## Feature

### Access
- Settings > On this phone has the line "Podcasts folder". It opens a page, a
  `SectionPage`, with two sections. The first one has the name of the folder, what it
  is for, and the button that chooses one. The second one is "Stop using this
  folder"; with no folder, it is not there.
- The user picks the folder in the screen of Android, from this page or
  before a first download. This gives the app its access, to read and to write.
  The app asks for no permission: see
  [decision 0006](../decision/0006-access-to-the-picked-folder.md).
- Before this choice there is no folder: no card, and no question.
- The app has one access only. Another folder takes the place of the one
  before.
- Android can close the app while its picker shows, and the answer of the pick
  then has no one to go to. `MainActivity` takes the access all the same:
  without this step, Android forgets it. At start, and on each return to the
  app, an app with no folder takes the folder of this access
  (`LocalLibrary.findPicked`).
- Android can take the access back, in the settings of the app. Then the
  podcasts leave the list, and a card opens the page of the folder. The page
  tells the problem first. The same folder again gives everything back.
- A folder that is gone, or has another name, has the same card. The page tells
  it first too.
- "Stop using this folder", in this page, gives the access back to Android.
  The podcasts leave the list. The files and the progress stay.
- `PodcastsFolder.kt` opens, lists, reads and writes the files.
  `FolderAccess` is its interface in Dart.
- The rows keep the `file:` address of an episode: it is its identity.
  `LocalLibrary.playableUrl` gives the address that a player opens.
- The channel of the folder is a Flutter plugin, `podcasts_folder`: Flutter
  adds it to each engine. A headset can start the playback alone, and
  `audio_service` can make a new engine
  ([decision 0007](../decision/0007-folder-plugin.md)).

### Storage
- The podcasts of the folder are stored like online feeds: `Podcasts` and
  `Episodes` rows under `file:` feed URLs.
- `LocalFiles` keeps what each scan read.
- A local show opens in the same podcast screen as an online show.

### Scan
- The stored shows show at once. Then the app scans the folder.
- The app scans at start and on a pull. It also scans on a return to the app,
  and the folder of a show when its page opens, if the last scan is 10 seconds
  old or more. The rule is the one of the online feeds (`StoredSource`), with
  another age.
- Another folder and a save to the device scan at once.
- A scan reads only new or changed files: another size or another
  modification time. A pull on the page of a show reads all its files.
- A long scan stores what it has after each 20 files. Android can stop the app
  in the background: the next scan reads only the rest.
- A file that does not open keeps what the app knew, or its name alone. The
  next scan reads it again.
- A scan writes only its date when nothing changed, and the pages do not draw
  again.
- A file gone from the folder is deleted, with its progress and its place
  in the queue.
- A missing folder changes nothing: the app reports it, and the rows stay.
  Causes: the folder has another name, or the access is taken back.
- Another folder forgets the rows of the old folder and takes its episodes out
  of the queue, but keeps their progress. Back to the old folder, the episodes
  resume where they were.

### Layout
- Each subfolder of the root is one show, nested folders included.
- Files directly in the root make one show: `looseFilesTitle`.
- The title of a show is the name of its folder. Its author is the most
  common artist of its files.
- The title, the artist and the duration of an episode come from the tags.
  Without a title in the tags, the title is the name of the file. A file named
  `<yyyy-mm-dd> - <title>` gives its date and its title.
- The date of an episode comes from the tags. When the tags have only a year,
  the date of the file name comes first, then 1 January of this year.
  `id3_date.dart` reads the date of an MP3 file: `audio_metadata_reader` keeps
  only its year.
- The order is the newest first, then the files with no date. The name of the
  file decides between two equal dates, the last first.
- A date of 1 January shows as the year alone: most often, the tag has only a
  year. The order always uses the full date.
- The duration of an MP3 file comes from its frames: see
  [MP3 duration](mp3-duration.md).
- The cover of a show is the first of these: an image of its folder (`cover`,
  `folder`, `artwork` or `front`), the cover that a
  [download](downloads-in-folder.md) kept in the app, the cover in the tags. Then the
  rules are the same as online: see [Artworks](artworks.md).

## Examples
- Good: the user opens the app for the first time. It asks nothing. They choose
  a folder in the settings, and its podcasts show.
- Good: the user gives the folder another name. The app tells that it is
  missing, and the progress stays.
- Good: the user chooses another folder, then the old folder again. The
  episodes resume at their old progress.
- Good: the tags of three files have `2025`, `2024-03-10` and `2024`. The list
  shows them in this order, and the first one has the date "2025".
- Good: Android closes the app behind its picker. The user taps "Allow", and
  the app opens on the podcasts of the folder.
- Bad: the user gives the access to the folder, and the app then asks for the
  audio files of the phone.
- Bad: each return to the app reads all the files again, and the scan
  takes many seconds.
