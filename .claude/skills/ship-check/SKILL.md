---
name: ship-check
description: Use before committing, pushing or opening a pull request in this repo - the exact checks to run for Go, the iPhone app and the web server, and how to chain the commit on them so a failure can't slip through.
---

# Before a commit or PR

Run what the change touches; every step must exit 0. Never pipe `make` or
`xcodebuild` into `tail`/`grep` (the pipe's status hides the failure); if you
want less output, redirect to a file and check `$?`.

| Changed | Run |
|---|---|
| anything Go (cmd, internal, mobile) | `make check && make lint` |
| mobile/ or internal/ used by mobile | + `make ios-core` |
| ios/ or mobile/ | + push, then `gh pr checks`: CI builds Debug and Release and runs the unit tests and Chapter 1 UI tests |
| apps/ | + `npm ci && npx turbo run lint typecheck test build` (at the repo root) |
| internal/ui goldens | + read the golden diff (`golden` skill) |

`make check` is what CI runs: gofmt, `scripts/check-file-length.sh` (500-line
limit, baseline in scripts/file-length-baseline.txt), `make contentcheck`,
`go vet`, `go build`, `go test ./...`. `make lint` is golangci-lint v2.14.0.

## What a merge waits for

- `gate` (.github/workflows/ci.yml): every check the change needs ran and
  passed. CI also runs the tests at 23:xx local time, builds the server the way
  Vercel does on a real Postgres, and starts it.
- `guard` (scripts/ci/guard.py): fails when a change removes tests, skips one,
  silences a linter, raises a file's length allowance or edits the checks. Put
  it back. If the change is right, ask Clint to add the label
  `weaker-checks-ok`; never add it yourself.
- The iPhone screen tests CI runs are listed in ios/ui-tests-in-ci.txt. Add a
  screen's tests there with the screen; only taking one out needs the label.
- After the merge, `Live` waits for Vercel and asks the server and the website
  what a phone would (`scripts/check-live.sh`).

## The commit, chained on the checks

```bash
make check && make lint && git add <files> && git commit -m "$(cat <<'EOF'
<Sentence-case summary of what changes for the player or developer>

<Why, and what was checked.>

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
EOF
)"
```

iOS: no `xcodebuild test`, `scripts/sim-test.sh` or simulator on the MacBook
(Clint, 2026-12-24: they push the load past 600 and the Mac is unusable).
Commit on the Go checks, push, and let CI test it; its screenshots are the
run's artifacts.

Web too:

```bash
make check && make lint && npm ci && npx turbo run lint typecheck test build && git commit ...
```

Never `make ios` (sound, shared simulator). Never `--no-verify`.

## Before the PR

- `git fetch origin && git merge origin/master` (or rebase a private branch),
  then the checks again.
- `make check` fails if a private or generated file is tracked, a key is
  committed, or a catalogue picture isn't shrunk (internal/reporules).
- Branch from origin/master; PR to master; merge commits only (`merge-stack`).
- PR body: what changed, how it was checked (commands and results), the
  screenshot for UI work, `Refs #N` / `Fixes #N`, and end with
  `🤖 Generated with [Claude Code](https://claude.com/claude-code)`.

```bash
gh pr create --base master --head <branch> --title "<summary>" --body-file "$D/body.md"
gh pr checks <N> --watch      # CI runs make check and make lint on ubuntu
```

(`D=$(mktemp -d); trap 'rm -rf "$D"' EXIT` for the body file; no fixed /tmp paths.)
