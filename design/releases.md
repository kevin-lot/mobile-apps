# Versions and releases

The build tasks (`local:*`) run in the folder of an app: its `mise.toml`
gives the name of the app, its Android package and the prefix of its tags.

| App | Folder | Tag of version 1.2.3 |
|---|---|---|
| Podkast | `apps/podkast` | `podkast-v1.2.3` |
| Meteok | `apps/meteok` | `meteok-v1.2.3` |

The tasks also run from a subfolder of an app. Only the releases of Podkast
become the latest release of the repository (`APP_LATEST_RELEASE`).

The tags `v1.0.0` to `v1.7.1` are the releases of Podkast before the
workspace. The tag `podkast-v1.7.1` is on the same commit as `v1.7.1`: the
build numbers of Podkast keep growing, and the phone accepts each new build
as an update.

`mise run local:deploy-apk` builds for 64-bit ARM phones only (almost all
phones today): the APK is 24 MB instead of 66 MB. It sets the version from
git. When one phone is ready, it installs the APK as an update. It does not
install an older build over a newer one. A phone is ready when it is the
only one connected and it allows USB debugging.

The version comes from the git tags of the app, written in no file:

- A commit tagged `podkast-v1.2.3` is version `1.2.3`. A later commit is
  `1.2.3-4-gabc1234` (4 commits after, then its hash), with `-dirty` when
  tracked files have changes. Before the first tag: `0.0.0`.
- The build number (Android's `versionCode`, at most 2 100 000 000) is
  made from the version: `MAJOR·10⁷ + MINOR·10⁵ + PATCH·10³ + commits since
  the tag`. `1.2.3` is `10203000`, 4 commits later `10203004`. It grows with
  every version and every commit, so the phone accepts each build as an
  update. Limits: minor and patch up to 99, up to 999 commits between two
  tags. The commits of all the apps count. Before its first tag, an app
  counts all the commits of the repository: give it a tag before 999.
- Each app shows its version at the bottom of the settings. Podkast also
  gives it in the User-Agent (`Podkast/1.2.3`).

To publish a release of Podkast (for Meteok: `apps/meteok` and
`meteok-v1.2.3`):

```bash
cd apps/podkast
```

```bash
git tag podkast-v1.2.3
```

```bash
git push origin podkast-v1.2.3
```

```bash
mise run local:create-release
```

`mise run local:create-release` builds the APK on this computer, so it is
signed with the same key as the app on the phone, and the phone accepts it
as an update. It does not install the APK: run `mise run local:deploy-apk`
for that. It creates the GitHub release `podkast-v1.2.3` with
`podkast-1.2.3.apk` and the list of the commits of the app folder since the
previous tag of the app. Use a minor version (`1.3.0`) for features, a
patch version (`1.2.4`) for fixes.
