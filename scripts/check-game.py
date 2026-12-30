#!/usr/bin/env python3
"""Fails unless the folder the iPhone app carries holds the whole 3D game:
every chapter, and every file its pages name. The game isn't in git, so
without this an App Store build made with no game, or half of one, succeeds.

  scripts/check-game.py [FOLDER] [CHAPTERS]     default: ios/chapter 8
"""
import re
import sys
from pathlib import Path

folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'ios' / 'chapter'
chapters = int(sys.argv[2]) if len(sys.argv) > 2 else 8
wrong = []
names = re.compile(r'''["'(`](?:\./)?((?:s|three)/[\w.\-/]+\.[a-z0-9]{2,5})["')`?](?!:)''')  # not an import map's keys

if not folder.is_dir():
    sys.exit(f'check-game: no game in {folder}. Fill it with scripts/ios-game.py; UNSIGNED=1 archives without one.')
for page in ['index.html'] + [f'c{n}.html' for n in range(1, chapters + 1)]:
    p = folder / page
    if not p.is_file() or p.stat().st_size == 0:
        wrong.append(f'{page} is missing or empty')
asked = set()
for f in [*folder.glob('*.html'), *folder.glob('s/*.js'), *folder.glob('s/*.css')]:
    for name in names.findall(f.read_text(encoding='utf8')):
        # Pages name files from the folder's top; files in s/ from there too.
        name = name.replace('three/addons/', 'three/jsm/')  # as the pages' import maps have it
        asked.add(name)
        if not (folder / name).is_file():
            wrong.append(f'{f.name} asks for {name}, which is not there')
empty = [f for f in folder.rglob('*') if f.is_file() and f.stat().st_size == 0]
wrong += [f'{f.relative_to(folder)} is empty' for f in empty]
if not list(folder.glob('s/film.*.mp4')):
    wrong.append('there are no films')
if wrong:
    sys.exit('check-game: ' + '\n  '.join([f'{len(wrong)} problem(s) in {folder}:', *sorted(set(wrong))[:40]]))
print(f'check-game: {chapters} chapters, {len(asked)} files named and there')
