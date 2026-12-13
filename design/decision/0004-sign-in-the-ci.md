# 0004. Sign the APKs in the CI
- Date: 2026-12-13
- Status: accepted

## Context
With [decision 0003](0003-release-for-each-commit.md), `release.yml` signed the APKs after the CI,
and a pull request tested the signature in the job `package`, with a temporary key.

- `gitree` and `lokal-drive`, the other projects of the user that sign, do it in `ci.yml`. The
  models of Hardening ask for this form now.
- A test of the signed APKs had no place: the CI ended before the signature.

## Decision
The job `sign-apk` is in `ci.yml`, after `package`, for the two apps. The input `release` of the
workflow chooses the key:

| Run | Key |
|---|---|
| Pull request | A temporary key, that the job makes and forgets |
| Release | The release key, from the environment `signing` |

`release.yml` keeps three jobs: `create-tag`, `ci` and `create-release`. All the rest of decision
0003 stays.

## Other options
- Keep the signature in `release.yml`: `ci.yml` has one mode, and no secret goes to it. But the
  projects stay different, and a test of the signed APKs needs a change of the two workflows.
- Add a test of the signed APKs now. The user prefers to have the same form first.

## Consequences
- A test of the signed APKs is one more job after `sign-apk`, and its name in the `needs` of
  `check-all-jobs`.
- `release.yml` calls the CI with `secrets: inherit`. Only `sign-apk` names the environment
  `signing`, which accepts only `main`.
- Without the release key, `check-all-jobs` of a release fails too, and nothing is public.
- A pull request gives signed APKs (`dist-android`), but with another key: the phone refuses them as
  an update.
