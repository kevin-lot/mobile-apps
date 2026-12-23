# 0004. Sign the APKs in the CI
- Date: 2026-12-13
- Status: replaced by [0010](0010-playstore.md)

## Context
With [decision 0003](0003-release-for-each-commit.md), `release.yml` signed the APKs after the CI,
and a pull request tested the signature in the job `package`, with a temporary key.

- The workflow models of Hardening now ask for the signature in `ci.yml`.
- A test of the signed APKs had no place: the CI ended before the signature.

## Decision
The job `sign-apk` is in `ci.yml`, after `package`, for the two apps. A pull request signs with a
temporary key: its APKs are never those of a release.

`release.yml` keeps three jobs: `create-tag`, `ci` and `create-release`. All the rest of decision
0003 stays.

## Other options
- Keep the signature in `release.yml`: `ci.yml` has one mode, and no secret goes to it. But the
  workflows do not follow the models, and a test of the signed APKs needs a change of the two files.
- Add a test of the signed APKs now. The user prefers to follow the models first, with no new test.

## Consequences
- A test of the signed APKs is one more job after `sign-apk`, and its name in the `needs` of
  `check-all-jobs`.
- When the signature fails, `check-all-jobs` of a release fails too, and nothing is public.
- A pull request gives signed APKs (`dist-android`), but with another key: the phone refuses them as
  an update.
