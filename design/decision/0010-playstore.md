# 0010. The apps come from Google Play
- Date: 2026-12-22
- Status: accepted

## Context
The phone got the apps from the APKs of the GitHub releases, with Obtainium. The user now has an
account of Google Play, and wants one source for the updates. For a new app, Google Play takes only
a bundle (AAB), and makes the APK of each phone from it.

## Decision
The CI builds bundles only, for the two apps. Each release goes to the **internal test** of Google
Play. This replaces [decision 0004](0004-sign-in-the-ci.md).

| Step | Job | Workflow |
|---|---|---|
| Build the two bundles, with no signature | `package` | `ci.yml` |
| Sign them | `sign-bundle` | `ci.yml` |
| Create the GitHub release, with the two bundles | `create-release` | `release.yml` |
| Send each app to the internal test | `publish-playstore` | `release.yml` |

### The keys
Google makes and keeps the key that signs the APKs of the phones (Play App Signing). The two apps
have the same key: Android can then give one app an access that only the other one has.

GitHub keeps no password of Google.

### The computer
It still builds and installs an APK of the dev app
([decision 0005](0005-dev-and-official-apps.md)). The flavor `prod` has no signature there.

## Other options
- Keep an APK in the GitHub release, for Obtainium: two sources for the updates.
- Give the release key of the old APKs to Google: the app of Google Play updates the installed one,
  which keeps its data. But the user must keep this key safe forever, only to prevent one new
  install.
- One release key for each app: an access between the two apps then needs more settings. The key
  cannot change after an open test or a release to production.
- A GitHub release with no file: `generated:hardening:create-release` refuses it.
- An action or fastlane to send the bundles: more code of other people in the job that can publish.
  The API needs four calls.

## Consequences
- Obtainium has no new version after this change.
- The phone refuses the app of Google Play over the old one: the signature is not the same. The change
  of source needs one new install of each app.
- Google Play accepts each version code one time. A new run of the failed jobs sends only the app
  that failed.
- An error of Google Play makes the release red, but the GitHub release can be public.
- A public app needs a closed test first: 12 testers for 14 days. It is another decision.
