# 0014. The keys are in the encrypted storage
- Date: 2026-12-23
- Status: accepted

## Context
[Decision 0003](0003-token-in-the-code.md) kept the keys of the user in
`shared_preferences`, not encrypted. The reason was Linux: the encrypted
storage needs a library of the system there.
[Decision 0013](0013-android-only.md) removed Linux.

## Decision
This decision replaces the storage of the key in decision 0003.

- The keys of Rainbow and of the portal are encrypted with a key of the
  Android Keystore (`flutter_secure_storage`), as the Podcast Index key of
  Podkast.
- The code is in a new package, `packages/shared_storage`: the two apps use the
  same `SecretStorage`.
- The app does not read the keys of the old storage: the user enters them
  again.

## Other options
- `SecretStorage` in `shared_ui`: this package is the design of the apps, and a
  storage is not a part of it.
- One package `shared` for the design and the storage: its name does not tell
  what it has, and all the common code would go there.
- A copy of the class in Meteok: two copies to keep the same.
- Code that moves the old keys: it runs one time, and it stays in the app.

## Consequences
- The old copy of a key stays on the phone, not encrypted, after the update from
  a version before this decision. The user removes it: "Remove" for each key
  before the update, or the data of the app cleared after it.
- A key that the Keystore cannot decrypt counts as no key: the app starts, and
  the user enters it again.
- A new secret of an app goes in `SecretStorage`, never in
  `shared_preferences`.
