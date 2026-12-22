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
| Sign them with the upload key (a temporary key for a pull request) | `sign-bundle` | `ci.yml` |
| Create the GitHub release, with the two bundles | `create-release` | `release.yml` |
| Send each app to the internal test | `publish-playstore` | `release.yml` |

### Two keys
- The **upload key** proves to Google that a bundle comes from the CI. If it leaks, Google replaces
  it.
- The **release key** signs the APKs that the phones get. Google made it and keeps it (Play App
  Signing): the CI and the user do not have it. The two apps have the same key, the one of Podkast:
  Android can then give one app an access that only the other one has.

### No password of Google in GitHub
`publish-playstore` uses Workload Identity Federation: GitHub signs the identity of the job, and
Google gives it a token of 15 minutes.

### The computer
It still builds and installs an APK of the dev app
([decision 0005](0005-dev-and-official-apps.md)). The flavor `prod` has no signature there.

## Other options
- Keep an APK in the GitHub release, for Obtainium: two sources for the updates, and the release key
  stays in the CI.
- Give the release key of the old APKs to Google: the app of Google Play updates the installed one,
  which keeps its data. But the user must keep this key safe forever, only to prevent one new
  install.
- One release key for each app: an access between the two apps then needs more settings. The key
  cannot change after an open test or a release to production.
- A GitHub release with no file: `generated:hardening:create-release` refuses it.
- A JSON key of a Google service account: a password with no end date in GitHub.
- An action or fastlane to send the bundles: more code of other people in the job that can publish.
  The API needs four calls.

## Consequences
- Obtainium has no new version after this change.
- The phone refuses the app of Google Play over the old one: the signature is not the same. The user
  makes a backup of Podkast, uninstalls the two apps, then installs them from Google Play. Meteok
  has no backup: the user enters the keys and the places again.
- Google Play accepts each version code one time. A new run of the failed jobs sends only the app
  that failed.
- An error of Google Play makes the release red, but the GitHub release can be public.
- A new app needs its page in the Play Console, a first bundle sent by hand, and its name in the
  matrix of `publish-playstore`.
- A public app needs a closed test first: 12 testers for 14 days. It is another decision.
