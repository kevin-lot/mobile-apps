# 0002. Linux is a second platform, for tests
- Date: 2026-12-11
- Status: replaced by [0013](0013-android-only.md)

## Context
[Decision 0001 of the repository](../../decision/0001-monorepo.md) makes
Android the only platform of Meteok. Each try of a change needs the phone:
a build of the APK, then an install. A change of the screen is slow to try.

## Decision
This decision replaces the part "Platform" of decision 0001 of the
repository, for Meteok only.

### Platforms
- Android stays the platform of the app: the releases and the installs are
  for the phone only.
- Linux is a second platform, for tests on the computer of the developer.
  No release for Linux. It is temporary: it goes when the development
  needs it no more.
- Linux needs no library of the system: no package to install for it.

### Place
- On Linux, the place is fixed: the middle of Bordeaux. The interface
  `PlaceSource` gives the place: `DevicePlace` (the location service) on
  Android, `FixedPlace` on Linux.

### Run
- The task `local:run-linux` runs the app on Linux. It stops in an app
  without a `linux` folder.
- The window has the size of a phone.

## Other options
- The place from GeoClue, the location service of the desktop: the place
  of the computer is not a place to test, it can be wrong or slow, and it
  can be outside France.
- The Android emulator: it needs a large image and more memory, and a build
  for each try, as the phone.

## Consequences
- The code of Meteok must work on Linux too. An API of Android needs a
  check of the platform, or an answer for Linux.
- The buttons "Open settings" of the location call geolocator, which has
  no settings on Linux. They do not show on Linux: the fixed place gives no
  problem of location.
- The tests of the problems of location are on the phone, or in the widget
  tests.
- Podkast stays Android only.
