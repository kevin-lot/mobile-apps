# 0005. A dev app beside the official one
- Date: 2026-12-13
- Status: accepted

## Context
A build of a computer had the Android id of the release, so the phone saw one app. The release gets
its own key, and the phone refuses an update with another key: a try on the phone then needed an
uninstall, which deletes the data of the user.

## Decision
Each app has two flavors of Android and Flutter, `dev` and `prod`:

| | `dev` | `prod` |
|---|---|---|
| Who builds it | A computer | The CI, for a release |
| Name | Podkast Dev, Meteok Dev | Podkast, Meteok |
| Android id | `me.kevinlot.<app>.dev` | `me.kevinlot.<app>` |
| Logo | With a band "DEV" | The official one |
| Key | The debug key of the computer | The release key |

- The flavor does not change the mode: `local:deploy-apk` builds the dev app in release mode, as
  fast as the official one.
- `default-flavor` in `pubspec.yaml` is `dev`: a build that names no flavor is never the official
  app. Only `local:package` asks for `prod`.
- The logo shows the dev app on the phone and in the app. The dev app imports the official drawing,
  makes it smaller and adds the band.

### The logo has one source
- Each app has two SVGs, `background.svg` and `foreground.svg`, and the two apps share
  `dev_band.svg`. The repository has no PNG and no copy of a drawing.
- At each build, Gradle converts the SVGs to the vector format of Android, with the converter of
  the Android tools (`Svg2Vector`).
- The Flutter code shows the same SVGs, with the package `flutter_svg`.

## Other options
- A band on each screen, as the "DEBUG" of Flutter: it covers a part of the app. Flutter still shows
  its own one in debug mode.
- The build mode in place of the flavor: the dev app and the release are both in release mode.
- The debug key for the releases: no second app, but its password is public.
- PNG files made from the SVGs by a task: 12 files for each app, and a command to run after each
  change.
- An SVG of the dev logo that imports the official one: SVG permits it, but `Svg2Vector` and
  `flutter_svg` do not follow a link to another file.

## Consequences
- The two apps have their own data on the phone. They read the same `Podcasts/` folder.
- A test of a migration of the data needs a backup of the official Podkast, restored in the dev one.
- A change of an SVG changes the launcher icon and the logo of the official app and of the dev app,
  with no command to run.
- `flutter_svg` does not accept the last versions of the package `xml`, which reads the RSS feeds of
  Podkast: it stays at 7.0.1 until `flutter_svg` accepts a newer one.
- `Svg2Vector` is not a public API of the Android tools: an update of them can break the build.
- The tests run as the dev app, because it is the default flavor.
