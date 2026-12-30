#!/usr/bin/env python3
"""Fails when a pull request makes the checks weaker: fewer tests, tests or
linters switched off, a longer allowance for a long file, or an edit to the
checks themselves. The label `weaker-checks-ok`, which only Clint puts on,
lets one such pull request through.

  guard.py FILES.json [LABEL ...]

FILES.json is GitHub's list of the pull request's files, with their patches.
The workflow runs master's copy of this file, so a pull request that edits it
is judged by the old one.
"""
import json
import re
import sys

LABEL = 'weaker-checks-ok'
BASELINE = 'scripts/file-length-baseline.txt'
SCREENS = 'ios/ui-tests-in-ci.txt'  # adding a test is free, taking one out isn't

# The checks themselves. Any edit needs a look.
CHECKS = re.compile(
    r'^\.github/workflows/(ci|ios|web|guard|live)\.yml$|^\.golangci\.yml$|^scripts/ci/|^scripts/check-|^turbo\.json$'
    r'|^apps/[^/]+/(eslint\.config\.mjs|vitest\.config\.ts|tsconfig\.json|turbo\.json)$|^internal/reporules/')
# In files that hold more than checks, only a removed line that ran one.
RUNS_A_CHECK = {
    'Makefile': re.compile(r'go test|go vet|go build|gofmt|golangci|scripts/check-|contentcheck|^check:|^lint:|^ios-archive:'),
    'package.json': re.compile(r'"(lint|typecheck|test|build|vercel-build)":'),
}
TEST = {
    'go': re.compile(r'^func (Test|Fuzz)\w*\('),
    'swift': re.compile(r'\bfunc test\w*\(|@Test\b'),
    'ts': re.compile(r'^\s*(it|test)(\.each\b.*)?\('),
}
OFF = {
    'go': re.compile(r'\b[tbf]\.Skip(f|Now)?\(|^//go:build ignore'),
    'swift': re.compile(r'\bXCTSkip|\.disabled\(|swiftlint:disable'),
    'ts': re.compile(r'\b(it|test|describe)\.(skip|only|todo|skipIf|runIf)\b|eslint-disable|@ts-(ignore|nocheck|expect-error)'),
}


def language(path):
    ext = path.rsplit('.', 1)[-1]
    return {'go': 'go', 'swift': 'swift', 'ts': 'ts', 'tsx': 'ts', 'mjs': 'ts', 'js': 'ts'}.get(ext)


def is_test(path):
    return bool(re.search(r'_test\.go$|^ios/(UI)?Tests/.*\.swift$|\.test\.tsx?$', path))


def lines(patch, sign):
    return [l[1:] for l in patch.splitlines() if l.startswith(sign)]


def lengths(rows):
    return {p: int(n) for n, p in (r.split() for r in rows if r.strip())}


def judge(files):
    found = []
    tests = off = 0
    where_off = []
    for f in files:
        path, old = f['filename'], f.get('previous_filename') or f['filename']
        patch = f.get('patch')
        for p in sorted({path, old}):
            if CHECKS.search(p):
                found.append(f'{p} is one of the checks, and it changes')
        if old == SCREENS and path != SCREENS:
            found.append(f'{SCREENS}, the iPhone screen tests that run on GitHub, is now {path}')
        if patch is None:
            # Unchanged renames have no patch, nor does one too long to show.
            if f['status'] == 'renamed' and not f.get('changes'):
                if is_test(old) and not is_test(path):
                    found.append(f'{old} no longer runs as a test: it is now {path}')
                continue
            if is_test(path) or is_test(old) or {path, old} & {BASELINE, SCREENS}:
                found.append(f'{path} changes too much to read here')
            continue
        added, removed = lines(patch, '+'), lines(patch, '-')
        if path == BASELINE:
            before = lengths(removed)
            for p, n in lengths(added).items():
                if n > before.get(p, 0):
                    found.append(f'{p} may now be {n} lines long' + (f', up from {before[p]}' if p in before else ''))
        if path == SCREENS:
            kept = {a.strip() for a in added}
            found += [f'the iPhone screen test {r.strip()} would no longer run on GitHub' for r in removed
                      if r.strip() and not r.startswith('#') and r.strip() not in kept]
        for name, runs in RUNS_A_CHECK.items():
            if path.rsplit('/', 1)[-1] == name:
                kept = [a.strip().rstrip(',') for a in added]
                found += [f'{path} no longer has: {r.strip()}' for r in removed
                          if runs.search(r.strip()) and r.strip().rstrip(',') not in kept]
        # A test counts only where it runs, so moving one to a file that
        # isn't a test file counts as removing it.
        if is_test(old) and (lang := language(old)):
            tests -= sum(bool(TEST[lang].search(l)) for l in removed)
        if is_test(path) and (lang := language(path)):
            tests += sum(bool(TEST[lang].search(l)) for l in added)
        lang = language(path)
        if lang:
            n = sum(bool(OFF[lang].search(l)) for l in added) - sum(bool(OFF[lang].search(l)) for l in removed)
            off += n
            if n > 0:
                where_off.append(path)
    if tests < 0:
        found.append(f'{-tests} more test(s) removed than added')
    if off > 0:
        found.append('a test or a linter is switched off in ' + ', '.join(where_off))
    return found


def main():
    with open(sys.argv[1], encoding='utf8') as f:
        files = json.load(f)
    found = judge(files)
    if len(files) >= 3000:
        found.append('more files change than GitHub lists (3,000)')
    if not found:
        print('guard: the checks are as strong as before')
        return 0
    allowed = LABEL in sys.argv[2:]
    for why in found:
        print(f'::{"warning" if allowed else "error"}::{why}')
    if allowed:
        print(f'guard: let through by the label {LABEL}')
        return 0
    print(f'guard: this makes the checks weaker, or could. Put them back, or ask Clint to add the label {LABEL}.')
    return 1


if __name__ == '__main__':
    sys.exit(main())
