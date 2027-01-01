#!/usr/bin/env python3
"""Puts recorded sounds in chapter 5 of the built 3D game, in place of the beeps
and hisses it makes itself: steps in grass, the staff's swing and hit, a clang off
armour, the big slam, splashes, and a gong when a fight starts.

  scripts/ios-game-sound.py [FOLDER]     FOLDER is ios/chapter by default

Run it after ios-game-scenery.py; ios-game.py does all of them. The sounds and
where they came from are in scripts/ios-game-sounds. Every change fits or nothing
is written, and a second run changes nothing. The mute button works on them as on
the others, and a sound that fails to load leaves the old one in its place.
"""
import re
import shutil
import sys
from pathlib import Path

if len(sys.argv) > 2:
    sys.exit(__doc__)
here = Path(__file__).resolve().parent
folder = Path(sys.argv[1]) if len(sys.argv) == 2 else here.parent / 'ios' / 'chapter'
CHAPTER = 5
ready = {}  # path: its new text


def fail(why):
    sys.exit(f'ios-game-sound: {why}')


def text(f):
    if f not in ready:
        if not f.is_file():
            fail(f'no {f}')
        ready[f] = f.read_text(encoding='utf8')
    return ready[f]


def change(f, old, new):
    t = text(f)
    if t.count(old) != 1:
        fail(f'{f.name}: "{old[:80]}" is there {t.count(old)} times, not once; update this script')
    ready[f] = t.replace(old, new)


page, shell = folder / f'c{CHAPTER}.html', folder / 'index.html'


def named(name):
    """The chapter's own file of this name; no other chapter may use it."""
    at = set(re.findall(rf'"(?:\./)?{re.escape(name)}":"(?:\./)?(s/[^"]+)"', text(page)))
    if len(at) != 1:
        fail(f'{page.name} names {name} {len(at)} times; update this script')
    at = at.pop()
    if any(at in p.read_text(encoding='utf8') for p in folder.glob('c*.html') if p != page):
        fail(f'another chapter uses {at} too; update this script')
    return folder / at


ui, game = named('ui.js'), named('game.js')
if 'function foley(' in text(ui):
    print('ios-game-sound: already there')
    sys.exit()

# ===== The player, beside the made sounds
change(ui, 'const PENTA=', (here / 'ios-game-foley.js').read_text(encoding='utf8') + 'const PENTA=')
change(ui, 'if(ac){noiseB=', 'if(ac){foleyLoad();noiseB=')
change(ui, 'export function music(f){', "export function music(f){if(f=='battle'&&mix.state.name!=f)foley('gong');")

# ===== What plays them
imports = re.findall(r"import\s*\{([^}]*)\}\s*from\s*'\./ui\.js'", text(game))
if len(imports) != 1:
    fail(f'{game.name} imports ui.js {len(imports)} times; update this script')
change(game, '{' + imports[0] + '}', '{' + imports[0] + ',foley}')
for name, old in {
    'step': 'hush(.05,350,.028)',
    'swing': 'hush(.22,k==2?500:900,.13,k==2?1800:2600)',
    'hit': "tone(180,.16,.2,'square',70);hush(.12,1500,.16,400)",
    'clang': "tone(1500,.35,.10,'square',1300);tone(2300,.5,.06,'triangle',2200)",
}.items():
    change(game, old, f"if(!foley('{name}')){{{old}}}")
change(game, 'hush(.7,1400,.22*n,400)', "if(!foley('splash',n))hush(.7,1400,.22*n,400)")
change(game, "boom=(k=1)=>{", "boom=(k=1)=>{if(foley('boom',k))return;")
# hitting the dragon, and sitting a thief down
for old in ("tone(180,.18,.24,'square',70)", "tone(180,.2,.24,'square',60)"):
    change(game, old, f"if(!foley('hit')){old}")

# ===== The files, listed where the chapter and the map page look for them
sounds = sorted((here / 'ios-game-sounds').glob('foley-*.mp3'))
change(page, 'NAMES={', 'NAMES={' + ''.join(f'"{f.name}":"s/{f.name}",' for f in sounds))
t = text(shell)
a = t.index(f'{{"n":{CHAPTER},"key"')
b = t.find('{"n":', a + 1)
b = len(t) if b < 0 else b
want = f'"{ui.relative_to(folder).as_posix()}"'
if t[a:b].count(want) != 1:
    fail(f'index.html lists {want} {t[a:b].count(want)} times for chapter {CHAPTER}; update this script')
ready[shell] = t[:a] + t[a:b].replace(want, ','.join([want, *(f'"s/{f.name}"' for f in sounds)])) + t[b:]

for f in sounds:
    shutil.copyfile(f, folder / 's' / f.name)
for f, t in ready.items():
    f.write_text(t, encoding='utf8')
print(f'ios-game-sound: {len(sounds)} sounds put in {folder}')
