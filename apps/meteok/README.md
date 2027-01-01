# Meteok

A weather app made with Flutter, for **Android 15** or later. It is a
personal app: built for my own devices only, in the internal test of Google
Play.

It shows the rain of the next hour where the phone is: when the rain
starts or stops, and a graph of the hour. Two other views show the rain
of the next 24 hours and of the 24 hours after them, with the lowest and the
highest temperature. The forecast comes from Rainbow.ai, and the maps of the
days from Météo-France.

All the docs: [doc/DOC.md](../../doc/DOC.md) of the root.

## Install

First set up the repository: [doc/install.md](../../doc/install.md) of the root (tools and packages).
Then, from the root:

```bash
cd apps/meteok
```

```bash
mise run local:deploy-apk
```

The app asks for two free keys in its settings (the logo at the top left).
They stay on the device, encrypted:

- Rainbow (developer.rainbow.ai): the forecasts and the map of Now. Without
  it, the app shows no forecast.
- Météo-France (portail-api.meteofrance.fr, APIs AROME and AROME-PI): the rain
  on the maps of +24 h and +48 h, the maps of the temperature, and its graph
  of Now.

The task installs the APK as an update when one phone is ready. Without one
phone ready, it only builds and tells why.

The task installs Meteok Dev: another app, beside the official Meteok of
Google Play, with its own data and a logo with "DEV".

Do not use `flutter run` on the phone: its build number is 1, so it
uninstalls the dev app and all its data. The tasks set a higher build
number.
