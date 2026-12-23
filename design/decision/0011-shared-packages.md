# 0011. Shared packages, one for each subject
- Date: 2026-12-23
- Status: accepted

## Context
[Decision 0001](0001-monorepo.md) puts code in a package only when the second
app needs it. `shared_ui` was the only package for a long time, and it had two
problems:

- It had code that is not a part of the design, for example the version of the
  app. The client of Podcast Index needed the package of the design for it.
- The two apps wrote the same code: the storage of the settings, the new tries
  of a request, the stores that a provider follows.

## Decision
This decision replaces the rule of decision 0001 about the shared packages.

### The packages
| Package | What it has |
|---|---|
| `shared_app` | What the app is (`app_flavor.dart`, `app_version.dart`), and how its Riverpod providers work (`providers.dart`) |
| `shared_http` | The HTTP client: how long it waits, if it tries again, the size limit of a body |
| `shared_storage` | What the app keeps on the phone: the settings, and the encrypted secrets |
| `shared_ui` | The design: the theme, the sizes, the widgets |

- A package has one subject, and its name tells it. No package `shared` or
  `shared_core`: all the code would go there.
- `shared_ui` can use `shared_app`. The other packages use no shared package.

### What goes in a package
- Code that the two apps need.
- A component that names nothing of its app, also before the second app needs
  it: `confirm`, `Messages` and `LoadFailed`.
- Code about the subject of one app (podcasts, weather) stays in this app.

### The HTTP client
Each app chooses its values, and they stay different:

| | Podkast | Meteok |
|---|---|---|
| Longest silence of a server | 30 seconds | 20 seconds |
| Longest wait for a whole answer | None: a download is long | 20 seconds for the data and the images of AROME, none for the tiles |
| New try after a closed connection | No | Yes. Not for the names of the towns, nor for the base map: its library tries its tiles again |

## Other options
- The version and the flavor stay in `shared_ui`: code with no widget needs the
  design for them.
- The same waits for the two apps: a download of Podkast is long, and an answer
  of Meteok is short.
- One package for all the code with no widget: its name would not tell what it
  has.

## Consequences
- Meteok does not read `shared_preferences` itself: `Settings` does it, and the
  tests use `MemorySettings`.
- The tiles of the maps of Meteok (Rainbow and the base map) had no limit. Now,
  a server that is silent for 20 seconds stops their request.
- A change of a shared package changes the two apps: look at both.
