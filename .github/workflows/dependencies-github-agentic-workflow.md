---
# The update of the Dart and Flutter packages, each Monday. The agent job is read
# only: the code of the new package versions (build_runner, tests) runs without a write token,
# and a separate job pushes the branch and opens the pull request. Its own branch and pull
# request. Compile with `gh aw compile dependencies-github-agentic-workflow`
# (design/development.md, "Dependencies").
checkout:
  # The branch of the open pull request, to add commits to it.
  fetch: ["*"]
  fetch-depth: 0
engine:
  # Claude Code's own flag: the schema has no effort key.
  args: ["--effort", "low"]
  id: claude
  model: claude-sonnet-5-5
env:
  # A long check stays in the foreground: the agent waits for its result.
  CLAUDE_CODE_DISABLE_BACKGROUND_TASKS: "1"
  # mise installs the tools from mise.lock: the URLs and the checksums are in it.
  MISE_LOCKED: "1"
  # mise reads the versions from the GitHub API: the firewall blocks the cache of mise
  # (mise-versions.jdx.dev).
  MISE_USE_VERSIONS_HOST: "0"
max-turns: 80
network:
  allowed:
    # The versions of the mise tools.
    - api.github.com
    # The OSV advisories (mise run hardening:audit).
    - api.osv.dev
    - dart
    - defaults
    # The downloads of the mise tools, the tasks of Hardening and the native library of sqlite3
    # (its build hook): all in `mise run local:check`.
    - github
on:
  # Each Monday, and by hand. gh aw chooses a fixed time of the day for this repository.
  schedule: weekly on monday
  workflow_dispatch:
permissions:
  contents: read
  pull-requests: read
safe-outputs:
  create-pull-request:
    if-no-changes: ignore
    preserve-branch-name: true
    # The pub files are the subject of the pull request. The other protected files (.github/,
    # CLAUDE.md) stay blocked.
    protected-files:
      exclude: [pubspec.lock, pubspec.yaml]
      policy: blocked
    # The branch of a closed pull request is made again from main.
    recreate-ref: true
    title-prefix: "build(deps): "
  push-to-pull-request-branch:
    if-no-changes: ignore
    protected-files:
      exclude: [pubspec.lock, pubspec.yaml]
      policy: blocked
    required-title-prefix: "build(deps): "
    # The merge of main into the branch is a merge commit.
    signed-commits: false
    target: "*"
  update-pull-request:
    # A new run adds its updates to the end of the body.
    operation: append
    required-title-prefix: "build(deps): "
    target: "*"
    title: false
steps:
  - uses: jdx/mise-action@7e2b3c3d1450331892809a84e22e30e3f52c1e92 # v5.5.0
    with:
      cache_key_prefix: mise-built
  # The coding rules, in a file that the agent reads.
  - name: Coding rules
    run: mise run hardening:prompt apply-guidelines --save-prompt /tmp/gh-aw/agent/apply-guidelines.md
timeout-minutes: 60
tools:
  # Claude Code's syntax; gh-aw adds the git commands that a pull request needs.
  bash:
    - "dart format:*"
    - "dart run build_runner:*"
    - "flutter pub:*"
    - "mise run hardening:audit"
    - "mise run hardening:check-code"
    - "mise run local:check"
  edit:
  # The time limit of a command, in seconds. The default is 60: too short for the check.
  timeout: 1800
---

# Update the Dart and Flutter packages

## Branch

Your branch is `deps/github-agentic-workflow`.

1. Look for an open pull request of this repository whose head branch is
   `deps/github-agentic-workflow`.
   - If there is one, run `git checkout deps/github-agentic-workflow`, then
     `git merge origin/main`. You add your commits to this pull request.
   - If there is none, run `git checkout -B deps/github-agentic-workflow origin/main`.
2. Before you change code, read `/tmp/gh-aw/agent/apply-guidelines.md`, the coding rules, and
   follow them. The task `hardening:fix-code` does not run here: fix each finding of
   `mise run local:check` yourself.

<!-- The steps: gh aw puts them before this text. -->
{{#runtime-import .github/prompts/dependencies.md}}

## Result

If you made commits, give the text of step 5:

- If the pull request of the section "Branch" is open, push your commits to it, and add the text
  to the end of its body.
- Else, create a pull request from the branch `deps/github-agentic-workflow`, with the text as
  its body.
