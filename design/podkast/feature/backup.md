# Backup
- Date: 2026-12-26
- Status: accepted

## Context
A backup and a restore need an explanation: what the file has, where it goes,
and what a restore replaces. The second line of a setting is too short for it.
The file and the steps of the restore:
[decision 0001](../decision/0001-backup.md).

## Feature
- Settings > Your data has the line "Backup and restore". It opens a page, a
  `FileActionsPage`.
- The page tells what a backup is for, what is in it, and what is not.
- Then it has two sections, each with a text and its button at the right:
  - "Back up now" writes the file. A message gives its folder and its name.
    A second tap during the backup does nothing;
  - "Choose a backup" opens the file picker. Podkast checks the file, then
    asks "Restore this backup?", then closes.
- Each button names its action.

## Examples
- Good: the user reads that the audio files are not in the backup before the
  user uninstalls the app.
- Good: the user picks a photo. The page says "Not a Podkast backup." and asks
  nothing.
- Bad: a button "Continue", that does not tell what it does.
