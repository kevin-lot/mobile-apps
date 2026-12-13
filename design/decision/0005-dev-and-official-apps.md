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
- The logo shows the dev app on the phone and in the app. The drawing stays the one of the official
  SVG files: `local:make-icons` makes it smaller and adds the band.

## Other options
- A band on each screen, as the "DEBUG" of Flutter: it covers a part of the app. Flutter still shows
  its own one in debug mode.
- The build mode in place of the flavor: the dev app and the release are both in release mode.
- The debug key for the releases: no second app, but its password is public.

## Consequences
- The two apps have their own data on the phone. They read the same `Podcasts/` folder.
- A test of a migration of the data needs a backup of the official Podkast, restored in the dev one.
- A change of the official logo needs `mise run local:make-icons`.
- The tests run as the dev app, because it is the default flavor.
