#!/usr/bin/env python3
"""Tests for the scripts here that decide whether a change may merge."""
import json
import os
import re
import subprocess
import unittest
from pathlib import Path

import guard

HERE = Path(__file__).resolve().parent
# A line in ios/ui-tests-in-ci.txt: a plain Class or Class/testName (same pattern as the check in .github/workflows/ios.yml).
SCREEN_LINE = re.compile(r'\A[A-Za-z_][A-Za-z0-9_]*(/test[A-Za-z0-9_]*)?\Z')


def f(name, patch, status='modified', **more):
    return {'filename': name, 'patch': patch, 'status': status, 'changes': 1, **more}


class Guard(unittest.TestCase):
    def stops(self, *files, why):
        found = guard.judge(files)
        self.assertTrue(any(why in x for x in found), found)

    def passes(self, *files):
        self.assertEqual(guard.judge(files), [])

    def test_ordinary_work(self):
        self.passes(f('internal/road/road.go', '-old()\n+new()'),
                    f('internal/road/road_test.go', '+func TestNew(t *testing.T) {'),
                    f('ios/App/Theme.swift', '+let a = 1'))

    def test_a_removed_test(self):
        self.stops(f('internal/road/road_test.go', '-func TestRoad(t *testing.T) {'), why='1 more test')
        self.stops(f('ios/Tests/CoreTests.swift', '-    @Test func a() {'), why='1 more test')
        self.stops(f('apps/web/tests/sync.test.ts', '-  it("syncs", async () => {'), why='1 more test')

    def test_a_moved_or_renamed_test(self):
        self.passes(f('a_test.go', '-func TestRoad(t *testing.T) {'), f('b_test.go', '+func TestRoadAgain(t *testing.T) {'))
        self.stops(f('a_test.go', '-func TestRoad(t *testing.T) {'), f('b.go', '+func TestRoad(t *testing.T) {'), why='1 more test')

    def test_a_test_file_renamed_out_of_the_way(self):
        self.stops(f('a_test.go.off', None, 'renamed', previous_filename='a_test.go', changes=0), why='no longer runs')

    def test_switched_off(self):
        self.stops(f('a_test.go', '+\tt.Skip("flaky")'), why='switched off in a_test.go')
        self.stops(f('ios/Tests/A.swift', '+    throw XCTSkip("later")'), why='switched off')
        self.stops(f('apps/web/tests/a.test.ts', '-  it("a", () => {\n+  it.skip("a", () => {'), why='switched off')
        self.stops(f('apps/web/lib/a.ts', '+// @ts-ignore'), why='switched off')

    def test_a_longer_file_allowed(self):
        b = 'scripts/file-length-baseline.txt'
        self.stops(f(b, '-557 a.go\n+600 a.go'), why='600 lines long, up from 557')
        self.stops(f(b, '+510 new.go'), why='new.go may now be 510')
        self.passes(f(b, '-557 a.go\n+540 a.go'))

    def test_the_iphone_screens_that_run(self):
        s = guard.SCREENS
        self.passes(f(s, '+RoadScreensUITests\n+StudyUITests/testTheRoad'))
        self.passes(f(s, '-ChapterUITests\n-# a note\n+RoadUITests\n+ChapterUITests'))
        self.stops(f(s, '-ChapterUITests'), why='ChapterUITests would no longer run')
        self.stops(f(s, '-ChapterUITests\n+# ChapterUITests'), why='no longer run')
        self.stops(f(s, '-ChapterUITests\n+ChapterUITests/testOne'), why='no longer run')
        self.stops(f('ios/old.txt', None, 'renamed', previous_filename=s, changes=0), why='is now ios/old.txt')
        self.stops({'filename': s, 'status': 'modified', 'changes': 9000}, why='too much to read')

    def test_a_screen_line_is_plain(self):
        for ok in ('ChapterUITests', 'StudyUITests/testTheRoad', 'A_1'):
            self.assertRegex(ok, SCREEN_LINE)
        for bad in ('ChapterUITests\r', 'ChapterUITests\f', ' ChapterUITests', 'Chapter UITests', 'A/b', 'A/testX/y', '/testX', '1A'):
            self.assertNotRegex(bad, SCREEN_LINE, repr(bad))

    def test_every_screen_test_named_exists(self):
        # Xcode runs nothing, and says nothing, for a name it doesn't know.
        root = HERE.parent.parent
        code = '\n'.join(p.read_text(encoding='utf8') for p in (root / 'ios/UITests').glob('*.swift'))
        # Read the bytes and split on \n only: read_text() and splitlines() both turn or drop a stray \r or \f, which ios.yml's `read` keeps.
        for name in (root / guard.SCREENS).read_bytes().decode('utf8').split('\n'):
            if not name or name.startswith('#'):
                continue
            self.assertRegex(name, SCREEN_LINE, f'{guard.SCREENS}: {name!r} is not a plain Class or Class/testName')
            cls, _, test = name.partition('/')
            body = re.search(rf'^(?:\w+ )*class {re.escape(cls)}\b.*?^}}', code, re.M | re.S)
            self.assertTrue(body, f'{guard.SCREENS}: no class {cls} in ios/UITests')
            if test:
                self.assertRegex(body[0], rf'func {re.escape(test)}\(', f'{guard.SCREENS}: no {name} in ios/UITests')

    def test_the_checks_themselves(self):
        for name in ('.github/workflows/ci.yml', '.golangci.yml', 'scripts/ci/guard.py', 'apps/web/eslint.config.mjs', 'internal/reporules/rules_test.go'):
            self.stops(f(name, '+x'), why='one of the checks')
        self.stops(f('Makefile', '-\tgo test ./...'), why='no longer has: go test')
        self.stops(f('apps/web/package.json', '-    "lint": "eslint .",\n+    "lint": "true",'), why='no longer has')
        self.passes(f('Makefile', '+paint:\n+\tgo run ./cmd/artgen'))
        self.passes(f('apps/web/package.json', '-    "next": "16.4.6",\n+    "next": "16.4.7",'))

    def test_a_test_change_too_long_to_read(self):
        big = {'filename': 'a_test.go', 'status': 'modified', 'changes': 9000}
        self.stops(big, why='too much to read')


def run(script, stdin='', **env):
    return subprocess.run([HERE / script], input=stdin, text=True, capture_output=True, env={**os.environ, **env})


class Gate(unittest.TestCase):
    def gate(self, wanted, results):
        needs = {'changes': {'result': 'success', 'outputs': dict(zip(('go', 'web', 'ios'), wanted))}}
        needs |= {j: {'result': r} for j, r in zip(('go', 'web', 'ios'), results)}
        return run('gate.sh', NEEDS=json.dumps(needs)).returncode == 0

    def test_gate(self):
        yes, no = 'true', 'false'
        self.assertTrue(self.gate((yes, yes, yes), ('success',) * 3))
        self.assertTrue(self.gate((yes, no, no), ('success', 'skipped', 'skipped')))
        self.assertFalse(self.gate((yes, no, no), ('failure', 'skipped', 'skipped')))
        self.assertFalse(self.gate((yes, no, yes), ('success', 'skipped', 'cancelled')))
        self.assertFalse(self.gate((yes, no, yes), ('success', 'skipped', 'skipped')))
        self.assertFalse(self.gate(('', '', ''), ('skipped',) * 3))
        self.assertNotEqual(run('gate.sh', NEEDS='{"changes": {"result": "failure"}}').returncode, 0)

    def test_what_a_change_needs(self):
        def needs(*names):
            out = run('changed.sh', ''.join(n + '\n' for n in names)).stdout
            return [l.split('=')[0] for l in out.split() if l.endswith('=true')]
        self.assertEqual(needs('docs/plan.md', 'README.md'), [])
        self.assertEqual(needs('wiki/grammar/a.md'), ['go'])
        self.assertEqual(needs('docs/features.md'), ['go'])
        self.assertEqual(needs('apps/web/lib/a.ts'), ['go', 'web'])
        self.assertEqual(needs('internal/road/road.go'), ['go', 'ios'])
        self.assertEqual(needs('ios/AppStore/privacy-policy.md'), ['web'])
        self.assertEqual(needs('.github/workflows/ci.yml'), ['go', 'web', 'ios'])
        self.assertEqual(needs(), ['go', 'web', 'ios'])


if __name__ == '__main__':
    unittest.main()
