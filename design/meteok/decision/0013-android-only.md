# 0013. Android is the only platform
- Date: 2026-12-23
- Status: accepted

## Context
[Decision 0002](0002-linux-for-tests.md) added Linux, to try a change without
the phone. It was temporary, and it had a cost:

- The app had a layer for the place, `PlaceSource`, only to give a fixed place
  on Linux. The phone needs only the location service.
- A new API of Android needed an answer for Linux.
- The keys stayed out of the encrypted storage, because its Linux part needs a
  library of the system.

## Decision
Android is the only platform of Meteok, as for Podkast
([its decision 0004](../../podkast/decision/0004-android-only.md)).

- The `linux/` folder, the task `local:run-linux` and the fixed place go.
- The app reads the place from the location service, with no layer between them.
- No code looks at the platform.

## Other options
- Keep Linux for the tests: the unit and widget tests already run on the
  computer, without the Linux app.

## Consequences
- A feature needs no Linux version, and no check of the platform.
- To try the app by hand, use the phone: `mise run local:deploy-apk` or
  `mise run local:run-profile`.
- A test gives its own place with `devicePlaceProvider`.
- The keys can move to the encrypted storage, as in Podkast. This is not done.
