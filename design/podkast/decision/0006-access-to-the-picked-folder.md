# 0006. Access to the picked folder, no audio permission
- Date: 2026-12-14
- Status: accepted

## Context
The app read the podcasts folder by its path, with the permission
`READ_MEDIA_AUDIO`. This permission gives all the audio files of the phone, but
not the images: `cover.jpg` did not show.

The images need the access to the folder (Storage Access Framework). With the
two, Android asked two different questions for one folder. The app also asked
for the first one before the user chose a folder.

## Decision
The app reads and writes the folder only with the access that the user gives
when they pick it. It asks for no media permission.

### Reading the tags
Kotlin opens the files. Dart reads them by their descriptor, with `dart:ffi`:
the tag readers keep their code (`OpenedFile`).

Measured on the phone with 128 MP3 files: 4.4 to 6.0 s for a full scan, and 5.7
to 6.3 s by the paths. The tags are the same.

### Identity
The rows keep the `file:` addresses. The progress and the queue do not depend on
the access.

### Before the choice
There is no default folder. The picker opens at `Podcasts/`.

## Other options
- `READ_MEDIA_AUDIO` for the audio and the access to the folder for the images:
  two questions for one folder.
- `READ_MEDIA_IMAGES`: it gives all the photos of the phone.
- `MANAGE_EXTERNAL_STORAGE`: it gives all the files of the phone.
- A copy of each file in the cache to read its tags: too slow for files of
  60 MB.

## Consequences
- One question of Android, and an access to one folder only.
- The user picks the folder once after the update, also when it is `Podcasts/`.
- An episode of the folder has no path to open. New code asks
  `FolderAccess`, or `LocalLibrary.playableUrl` for a player.
- [Decision 0001](0001-backup.md) kept the default folder in a restore. There
  is no default any more: a folder that this phone does not have is not
  restored.
- The audio permission in [decision 0005](0005-android-15-minimum.md) is gone.
