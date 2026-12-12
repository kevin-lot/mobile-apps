# Meteok

A weather app made with Flutter, for **Android 15** or later. It is a
personal app: built for my own devices only, not published in a store.

It shows the rain of the next hour where the phone is: when the rain
starts or stops, and a graph of the hour. Two other views show the rain
of the next 24 hours and of the 24 hours after them, with the lowest and the
highest temperature. The forecast comes from Météo-France, so it covers mainland
France only.

All the docs: [doc/DOC.md](../../doc/DOC.md) of the root.

## Install

First set up the repository: the README of the root (tools and packages).
Then, from the root:

```bash
cd apps/meteok
```

```bash
mise run local:deploy-apk
```

For the rain maps, the app asks for a key of portail-api.meteofrance.fr in
its settings (the logo at the top left). Subscribe to the APIs AROME and
AROME-PI first, then make the key: it opens the two. It stays on the
device. The rain forecast needs no key.

The task installs the APK as an update when one phone is ready. Without one
phone ready, it only builds and tells why.

Do not use `flutter run` on the phone: its build number is 1, so it
uninstalls the app and all its data. The tasks set the build number from
git.

## Test on Linux

The app also runs on Linux, to try a change without the phone. Its place
is always Bordeaux. From `apps/meteok`:

```bash
mise run local:run-linux
```
