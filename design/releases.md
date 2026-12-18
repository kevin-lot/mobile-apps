# Versions and releases

Each commit of `main` is a release: GitHub gives it a tag, checks it, builds the two apps, signs
them and publishes them ([decision 0003](decision/0003-release-for-each-commit.md)). Nobody pushes a
tag or builds a release on a computer.

## The release

- Podkast and Meteok have one version. The release `v1.2.3` has the files `meteok-1.2.3.apk` and
  `podkast-1.2.3.apk`.
- The version comes from the Conventional Commits since the last release: the title of the pull
  request, and the commits that the body of its squash commit lists.

  | Commit | New version after `1.2.3` |
  |---|---|
  | `feat!:`, or `BREAKING CHANGE:` in the body | `2.0.0` |
  | `feat:` | `1.3.0` |
  | All the others (`fix:`, `docs:`, `ci:`…) | `1.2.4` |

- GitHub writes the notes of the release from the pull requests.
- The CI signs the APKs: with the release key for a release, and with a key that it forgets for a
  pull request ([decision 0004](decision/0004-sign-in-the-ci.md)).
- A check that fails stops the release: the commit keeps its tag, with no release. Run the failed
  jobs again, or merge a fix.

## The version of a build

`mise-tasks/local/lib/version.sh` reads the version from git. No file holds it.

- A commit tagged `v1.2.3` is version `1.2.3`. A later commit is `1.2.3-4-gabc1234` (4 commits
  after, then its hash), with `-dirty` when tracked files have changes. Before the first tag:
  `0.0.0`.
- The build number (Android's `versionCode`, at most 2 100 000 000) is
  `MAJOR·10⁷ + MINOR·10⁴ + PATCH·10² + BUILD`. `BUILD` is the number of the run of the release
  (`1`, then `2` when it runs again), and `99` on a computer.

  | Build | Number |
  |---|---|
  | Release `1.2.3` | `10020301` |
  | A build of a computer, after `1.2.3` | `10020399` |
  | Release `1.2.4` | `10020401` |

- The number grows with each release, so the phone accepts each one as an update. Limits: minor up
  to 999, patch and run up to 99. `mise-tasks/local/lib/version.test.sh` tests it.
- Each app shows its version at the bottom of the settings. Podkast also gives it in the
  User-Agent (`Podkast/1.2.3`).

## Build on a computer

A computer builds the dev app of Podkast and of Meteok. It is another app on the phone, beside the
official one, with its own data and a logo with "DEV"
([decision 0005](decision/0005-dev-and-official-apps.md)).

`mise run local:deploy-apk` runs in the folder of an app, or in a subfolder: the `mise.toml` of the
app gives its name and its Android package. It builds for 64-bit ARM phones only (almost all phones
today): the APK is 24 MB instead of 66 MB. When one phone is ready, it installs the dev app as an
update. It does not install an older build over a newer one. A phone is ready when it is the only
one connected and it allows USB debugging.

`mise run local:package` builds the APK of each official app in `dist/`, as the CI does. Do not
install them: the official apps of the phone come from the releases.

The phone accepts an update only with the signature of the installed app. With another signature,
for example the dev app of another computer, `local:deploy-apk` and `local:run-profile` stop, and
the app keeps its data.

## The old tags

The tags `v1.0.0` to `v1.7.1` and `podkast-v*` are the old releases of Podkast, and `meteok-v*` the
old releases of Meteok. `v1.110.0` starts the common version: its build number is higher than the
one of `podkast-v1.10.1`.
