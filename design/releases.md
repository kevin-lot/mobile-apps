# Versions and releases

Each commit of `main` is a release: GitHub gives it a tag, checks it, builds the two apps, signs
them and sends them to the internal test of Google Play
([decision 0003](decision/0003-release-for-each-commit.md),
[decision 0010](decision/0010-playstore.md)). Nobody pushes a
tag or builds a release on a computer.

## The release

- Podkast and Meteok have one version. The release `v1.2.3` has the bundles
  `meteok-1.2.3.aab` and `podkast-1.2.3.aab`: a phone cannot install them. The phone gets the apps
  from Google Play.
- The version comes from the Conventional Commits since the last release: the title of the pull
  request, and the commits that the body of its squash commit lists.

  | Commit | New version after `1.2.3` |
  |---|---|
  | `feat!:`, or `BREAKING CHANGE:` in the body | `2.0.0` |
  | `feat:` | `1.3.0` |
  | All the others (`fix:`, `docs:`, `ci:`…) | `1.2.4` |

- GitHub writes the notes of the release from the pull requests.
- The CI signs the bundles: with the upload key for a release, and with a key that it forgets for a
  pull request. Google Play signs the APKs with the release key.
- If only `publish-playstore` fails, run the failed jobs again: each app has its own job.
- A check that fails stops the release: the commit keeps its tag, with no release. Run the failed
  jobs again, or merge a fix.

## The version of a build

Only `generated:hardening:create-tag` chooses the version of a release. `release.yml` gives it to
`ci.yml` (input `version`), which gives it to `local:package` in `RELEASE_VERSION`.
`mise-tasks/local/lib/version.sh` reads only this variable: no task looks for a git tag.

- With `RELEASE_VERSION=1.2.3`, the version is `1.2.3`. Without it, in a pull request or on a
  computer, the version is `0.0.0` with the commit, for example `0.0.0+abc1234`. In a pull request,
  this commit is the merge commit that GitHub makes for the CI, not the last commit of the branch.
- The build number (Android's `versionCode`, at most 2 100 000 000) of a release is
  `MAJOR·10⁷ + MINOR·10⁴ + PATCH·10² + BUILD`. `BUILD` is the number of the run of the release
  (`1`, then `2` when it runs again), and `99` on a computer. A build with no release gets
  2 100 000 000.

  | Build | Number |
  |---|---|
  | Release `1.2.3` | `10020301` |
  | Release `1.2.3`, second run | `10020302` |
  | Release `1.2.4` | `10020401` |
  | `RELEASE_VERSION=1.2.3` on a computer | `10020399` |
  | A pull request, or a build of a computer | `2100000000` |

- The number grows with each release, so the phone accepts each one as an update. Limits: minor up
  to 999, patch and run up to 99. `mise-tasks/local/lib/version.test.sh` tests it.
- The dev app of a computer has the highest number: the phone accepts each build as an update of
  the dev app, also a build of an older commit.
- Each app shows its version at the bottom of the settings: the dev app shows `0.0.0+<commit>`. Podkast
  also gives it in the User-Agent (`Podkast/1.2.3`).

## Build on a computer

A computer builds the dev app of Podkast and of Meteok. It is another app on the phone, beside the
official one, with its own data and a logo with "DEV"
([decision 0005](decision/0005-dev-and-official-apps.md)).

`mise run local:deploy-apk` runs in the folder of an app, or in a subfolder: the `mise.toml` of the
app gives its name and its Android package. It builds for 64-bit ARM phones only (almost all phones
today): the APK is 24 MB instead of 66 MB. When one phone is ready, it installs the dev app as an
update, also a build of an older commit. It does not install a build with a lower number, for
example one made with `RELEASE_VERSION`. A phone is ready when it is the only one connected and it
allows USB debugging.

`mise run local:package` builds the bundle of each official app in `dist/`, as the CI does. They have
no signature, and a phone cannot install them: the official apps come from Google Play.

The phone accepts an update only with the signature of the installed app. With another signature,
for example the dev app of another computer, `local:deploy-apk` and `local:run-profile` stop, and
the app keeps its data.

## The old tags

The tags `v1.0.0` to `v1.7.1` and `podkast-v*` are the old releases of Podkast, and `meteok-v*` the
old releases of Meteok. `v1.110.0` starts the common version: its build number is higher than the
one of `podkast-v1.10.1`.
