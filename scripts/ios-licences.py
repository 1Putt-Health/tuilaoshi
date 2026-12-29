#!/usr/bin/env python3
"""Writes ios/App/Licences.txt, the licences Settings shows: every Go module in
the app's core, and what the 3D game carries. Run it when either changes.

  scripts/ios-licences.py

Needs go and npm.
"""
import re, subprocess, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RULE = '\n\n' + '-' * 60 + '\n\n'


def npm(tmp, name, *files):
    subprocess.run(['npm', 'pack', '--silent', name], cwd=tmp, check=True, stdout=subprocess.DEVNULL)
    tgz = max(Path(tmp).glob('*.tgz'), key=lambda f: f.stat().st_mtime_ns)
    to = Path(tmp) / tgz.stem
    to.mkdir()
    subprocess.run(['tar', '-xzf', tgz, '-C', to], check=True)
    tgz.unlink()
    return '\n\n'.join((to / 'package' / f).read_text(encoding='utf8').strip() for f in files)


groups = {}  # licence text -> the names it covers


def add(name, text):
    groups.setdefault(re.sub(r'[ \t]+\n', '\n', text).strip(), []).append(name)


with tempfile.TemporaryDirectory() as tmp:
    ofl = npm(tmp, '@fontsource/alegreya@6.0.1', 'LICENSE')
    add('three.js (the 3D game)', npm(tmp, 'three@0.187.0', 'LICENSE'))
    add('three-vrm (toon shading in the 3D game)', npm(tmp, '@pixiv/three-vrm@3', 'LICENSE'))
    add('Basis Universal transcoder (packed pictures in the 3D game), by Binomial LLC',
        'Licensed under the Apache License, Version 2.0; its text is with the Go modules below.\nhttps://github.com/BinomialLLC/basis_universal')
    add('Stroke order: Hanzi Writer data, from Make Me a Hanzi and Arphic Technology fonts',
        'Copyright 1999 Arphic Technology Co., Ltd., copyright 2016 Shaunak Kishore\n'
        'https://github.com/skishore/makemeahanzi\n\n' + npm(tmp, 'hanzi-writer-data@2.0.1', 'ARPHICPL.TXT'))
    add('Alegreya', ofl)
    body = ofl[ofl.index('This Font Software'):]
    add('LXGW WenKai Screen (cut down to the characters the game uses)',
        'Copyright 2021-2026 LXGW (https://github.com/lxgw/LxgwWenKai-Screen)\n'
        'Copyright 2021-2026 LXGW (https://github.com/lxgw/LxgwWenKai), with Reserved Font Name '
        "'霞鹜', '霞鶩', '落霞孤鹜', '落霞孤鶩' and 'LXGW'\n"
        'Copyright 2020 The Klee Project Authors (https://github.com/fontworks-fonts/Klee)\n\n' + body)
    add('The horse in the 3D game', 'Made from a model by Quaternius (https://quaternius.com), CC0 1.0: public domain.')

out = subprocess.run(['go', 'list', '-deps', '-f', '{{with .Module}}{{.Path}}|{{.Dir}}|{{.Main}}{{end}}', './mobile'],
                     cwd=ROOT, check=True, capture_output=True, text=True).stdout
for line in sorted(set(out.split())):
    path, where, main = line.split('|')
    if main == 'true':
        continue
    files = sorted(f for f in Path(where).iterdir() if re.match(r'(?i)(licen[cs]e|copying|notice)', f.name) and f.is_file())
    if not files:
        raise SystemExit(f'{path} has no licence file')
    add(path, '\n\n'.join(f.read_text(encoding='utf8').strip() for f in files))
goroot = subprocess.run(['go', 'env', 'GOROOT'], check=True, capture_output=True, text=True).stdout.strip()
add('Go', (Path(goroot) / 'LICENSE').read_text(encoding='utf8'))

text = RULE.join('\n'.join(names) + '\n\n' + t for t, names in groups.items())
(ROOT / 'ios' / 'App' / 'Licences.txt').write_text(text + '\n', encoding='utf8')
print(len(groups), 'licences,', len(text) // 1000, 'KB')
