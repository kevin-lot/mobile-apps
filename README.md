# Mobile apps

Two Flutter apps for **Android 15** or later, in one repository:

| App | Folder | What it does |
|---|---|---|
| Podkast | `apps/podkast` | Podcasts: search, downloads, queue, Cast, chapters. |
| Meteok | `apps/meteok` | The rain of the next hour where the phone is. |

They are personal apps: built for my own devices only, in the internal test
of Google Play.

All the docs: [doc/DOC.md](doc/DOC.md).

## Setup

1. Install the pinned tools with [mise](https://mise.jdx.dev)
   (`mise.toml`), and let mise read the `mise.toml` of each app:

   ```bash
   mise install
   ```

   ```bash
   mise trust apps/podkast/mise.toml
   ```

   ```bash
   mise trust apps/meteok/mise.toml
   ```

2. Get the packages of all the apps (one pub workspace):

   ```bash
   flutter pub get
   ```

3. Check all the apps, as the CI does:

   ```bash
   mise run local:check
   ```

## Build and install

The tasks of one app (`local:deploy-apk`, `local:run-*`) run in its folder.
For example, to build Podkast Dev and install it on the phone, beside the
official app:

```bash
cd apps/podkast
```

```bash
mise run local:deploy-apk
```

Each merge to `main` makes a
[GitHub release](https://github.com/kevin-lot/mobile-apps/releases), and sends
the two apps to the internal test of Google Play.
