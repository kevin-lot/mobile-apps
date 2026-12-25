# 0004. Android is the only platform
- Date: 2026-12-07
- Status: accepted

## Context

Podkast ran on Android and on Linux. Linux was only a test platform: the
user listens on the phone. Linux support had a cost:

- Audio on Linux needs libmpv, through `just_audio_media_kit` and
  `media_kit_libs_linux`. Without libmpv, the app started without audio.
- Many services had a Linux branch: the free space (`df`), the default
  folders, the secret store (libsecret), the cache folder, Google Cast and
  the page transitions.
- Some features were for one platform only. "Save to computer" was for
  Linux only, because a phone did not have the room for a whole podcast.

The user now wants to save podcasts on the phone. The phone has the room,
and the save dialog shows the free space.

## Decision

### Platform

Android is the only platform. The `linux/` folder, the Linux packages and
the Linux branches in the code go.

### Tests

The tests run on the computer, as before. The Android services have fakes
for the tests, for example `NoCaster`, `NoDownloadKeepAlive` and
`NoLoudnessBoost`. A fake is for the tests only.

### Save a podcast

"Save to computer" becomes "Save to phone", on the page of an online
podcast. The episodes go into the podcasts folder of the phone. This feature
is gone: see [decision 0009](0009-downloads-in-the-folder.md).

## Other options

| Option | Why not |
|---|---|
| Keep Linux as a test platform | The tests already run on the computer, without the Linux app. The Linux branches were code that the phone never runs. |
| Keep the save on Linux only | The user wants to keep podcasts on the phone, where the user listens. |

## Consequences

- A feature does not need a Linux version or a Linux check.
- Code reads Android paths directly, for example
  `/storage/emulated/0/Podcasts`.
- A fake that the app does not use goes in the tests, or stays only for
  the tests. Do not add a fallback for another platform.
- To test the app by hand, use the phone: `mise run local:deploy-apk` or
  `mise run local:run-profile`.
