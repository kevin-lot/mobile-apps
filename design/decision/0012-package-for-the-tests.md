# 0012. A shared package for the tools of the tests
- Date: 2026-12-25
- Status: accepted

## Context
The tests of the two apps wait for a file or an image in real time. Nine loops
did this, each with its own limit. Most of them stopped at the limit and told
nothing: the test failed later, with a message that did not help.

The packages of [decision 0011](0011-shared-packages.md) have no place for a
tool that needs `flutter_test`.

## Decision
A new package, `shared_testing`, has the tools of the tests of the two apps. It
completes the list of decision 0011, and follows its rules.

- An app has it in its `dev_dependencies`: it is not in the app of the phone.
- It uses no shared package.
- `real_time_tester.dart` has the waits: `waitUntil` and `waitFor`. At the limit, the
  test fails and tells what did not come.

## Other options
- A file in `shared_ui`: `flutter_test` would be a dependency of the apps.
- One copy for each app: a fix of one copy forgets the other one.

## Consequences
- A new test does not write its own loop: it waits with `waitUntil` or `waitFor`.
- A tool that knows an app stays in the tests of this app, for example
  `EpisodeOnScreen` of Podkast.
- The reading of a `Result` in a test stays in `shared_result`: it does not need
  `flutter_test`.
