# 0003. The token is in the code, the key of the map in the settings
- Date: 2026-12-12
- Status: accepted. [0014](0014-encrypted-keys.md) replaces its storage of the key,
  and [0015](../../decision/0015-one-design-for-the-apps.md) its way to the settings.

## Context
[Decision 0001](0001-rain-from-the-meteo-france-app.md) gives the token of
the rain API to the build, from a file out of git. Each build needs this
file. The rain map needs a second key, from the API portal of Météo-France.
This key is personal: each user gets one with an account.

## Decision
This decision replaces the part "Access" of decision 0001 about the token.

### Token of the rain
- The token of the Météo-France app is a constant of the code
  (`meteo_france_client.dart`). The library meteofrance-api publishes it:
  it is not a secret.
- It is not an official API. Météo-France did not give this token for
  other apps, and it can change or block it.
- When Météo-France refuses the token, the screen tells the user that
  Meteok may need an update. The user cannot change the token.

### Key of the map
- The user enters the key of the API portal in the settings, as the
  Podcast Index key of Podkast. The logo at the top left opens the
  settings.
- The key is in the private storage of the app (`shared_preferences`),
  not encrypted. Other apps cannot read it. This is temporary, while
  Linux is a platform for the development: the encrypted storage of
  Podkast needs a library of the system on Linux (libsecret).
- Android makes no backup of the app, on the cloud or to a new phone: the
  key stays on the device.
- Without the key, the map shows the base only, with a button to the
  settings.

## Other options
- The token in a file out of git, given to the build: each build needs the
  file, and each APK holds the token anyway.
- The token in the settings: the user must find it, and it is the same for
  all the users.
- The rain of the graph from AROME-PI, with the key of the portal: an
  official source, but steps of 15 minutes, not 5 to 10.
- The encrypted storage of Podkast (`flutter_secure_storage`): its Linux
  part needs `libsecret-devel` on the computer, for a platform that is
  only for the development.

## Consequences
- The rain of the next hour shows at the first start, with no setting.
- A new install asks for the key of the map once.
- If Météo-France blocks the token, the graph stops: then the graph can
  move to AROME-PI.
- When Linux goes, the key can go to the encrypted storage, as in Podkast.
- The file `secrets.json` of the old builds is not used. Git ignores it.
