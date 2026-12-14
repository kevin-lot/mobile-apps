# Device folder
- Date: 2026-12-07
- Status: accepted

## Context
The user keeps audio files in a folder of the phone. The app shows them as
podcasts, in the same screens as the online podcasts. `LocalLibrary` and
`LocalScanner` do this.

## Feature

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
- Another folder, a new permission and a save to the device scan at once.
- A scan reads only new or changed files: another size or another
  modification time. A pull on the page of a show reads all its files.
- A scan writes only its date when nothing changed, and the pages do not draw
  again.
- A file gone from the folder is deleted, with its progress and its place
  in the queue.
- A missing folder changes nothing: the app reports it, and the rows stay.
  Causes: a card is removed, or the permission is taken back.
- Another folder forgets the rows of the old folder, but not their
  progress. Back to the old folder, the episodes resume where they were.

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
  [save](save-to-device.md) kept in the app, the cover in the tags. Then the
  rules are the same as online: see [Artworks](artworks.md).

### Images of the folder
- The audio permission does not show the images: Android hides them from a
  plain path. The app reads them with the access that the user gives when they
  pick the folder in the settings (Storage Access Framework).
- `PodcastsFolder.kt` opens the picker, keeps the access after a restart, lists
  the images and reads them. `FolderAccess` is its interface in Dart.
- The audio files still use the plain path.
- There is no access before the first pick: the default folder, an update from
  an older version, a new install. The line of the folder in the settings then
  asks to choose it. Without it, the other covers show.
- The same folder again gives the access and scans. Nothing is forgotten.
- The app keeps one access only: the one of the last folder.
- Not used: `READ_MEDIA_IMAGES` and `MANAGE_EXTERNAL_STORAGE`. They open all
  the photos or all the files.

## Examples
- Good: the user removes the SD card. The shows stay, and the app tells
  that the folder is missing.
- Good: the user chooses another folder, then the old folder again. The
  episodes resume at their old progress.
- Good: the tags of three files have `2025`, `2024-03-10` and `2024`. The list
  shows them in this order, and the first one has the date "2025".
- Bad: each return to the app reads all the files again, and the scan
  takes many seconds.
