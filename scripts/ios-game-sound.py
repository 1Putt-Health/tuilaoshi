#!/usr/bin/env python3
"""Puts recorded sounds in the built 3D game, in place of the beeps and hisses it
makes itself. Every chapter gets steps that suit the ground and the big slam; the
ones with fights get the staff's swing and hit, a clang off armour and a gong when
a fight starts; and each place has its own: splashes, hooves, a temple bell, knocks,
creaking doors, a lock, a pot breaking.

  scripts/ios-game-sound.py [FOLDER]     FOLDER is ios/chapter by default

Run it after ios-game-scenery.py; ios-game.py does all of them. The sounds and
where they came from are in scripts/ios-game-sounds. Every change fits or nothing
is written, and a second run changes nothing. The mute button works on them as on
the others, and a sound that fails to load leaves the old one in its place.
"""
import json
import re
import shutil
import sys
from pathlib import Path

if len(sys.argv) > 2:
    sys.exit(__doc__)
here = Path(__file__).resolve().parent
folder = Path(sys.argv[1]) if len(sys.argv) == 2 else here.parent / 'ios' / 'chapter'
shell = folder / 'index.html'
ready = {}  # path: its new text
copied = set()

# Each sound: its parts, as ios-game-foley.js reads them (file, takes, level)
SOUNDS = {
    'grass': [['grass', 5, .22]], 'stone': [['stone', 5, .22]], 'sand': [['sand', 5, .12]],
    'swing': [['swish', 3, .4]], 'hit': [['wood', 3, .55], ['punch', 3, .9]], 'clang': [['metal', 3, .6]],
    'boom': [['rumble0', 0, 1.3], ['rock', 2, .9]], 'gong': [['gong0', 0, .9]], 'splash': [['splash0', 0, .62]],
    'clop': [['clop', 3, .12]], 'bell': [['bell0', 0, .8]], 'knock': [['knock', 2, .7]],
    'creak': [['creak', 2, .3]], 'lock': [['lock0', 0, .5]], 'pot': [['pot', 2, .5]],
}
STEP = 'hush(.05,350,.028)'
FIGHT = {
    'swing': 'hush(.22,k==2?500:900,.13,k==2?1800:2600)',
    'hit': "tone(180,.16,.2,'square',70);hush(.12,1500,.16,400)",
    'clang': "tone(1500,.35,.10,'square',1300);tone(2300,.5,.06,'triangle',2200)",
}
POOL = ('splash', 'hush(.4,1200,.12,400)', '.6')  # stepping off into the water
SPLASH = ('splash', 'hush(.7,1400,.22*n,400)', 'n')
KNOCK = ('knock', "tone(150,.09,.30,'triangle',85);hush(.05,900,.18,300)")
CREAK = ('creak', "tone(180,.5,.05,'sawtooth',260);hush(.4,500,.05,900)")
PLACE = "HM.on&&/^(%s)$/.test(HM.nm)?'%s':'%s'"
# Each chapter: whether it has fights, the ground underfoot (a sound, or the game's
# own variables that tell it), and what else: (sound, the made one it replaces, how loud)
CHAPTERS = {
    # the mountain; then inside the cave and the school, which stand off to the east
    1: (False, "p.x>300?'stone':'grass'", [
        POOL, ('splash', 'hush(.5,1200,.18,400)'), ('splash', 'hush(1.2,900,.28,200)'), ('splash', 'hush(1,1500,.2,350)')]),
    # his mountain again at the start and the end, by the same spot as the sea king's hall
    2: (True, "HM.on&&p.x>300?'grass':'stone'", [POOL, ('splash', 'hush(2.4,2600,.34,500)', '1.2')]),
    # the horses' field is further east than heaven's courts
    3: (False, "p.x>300&&p.x<1900?'stone':'grass'", [
        ('splash', 'hush(.6,1500,.16,600)', '.7'), ('splash', 'hush(.35,1400,.12,500)', '.5'),
        ('clop', "tone(210,.05,.05,'square',120)")]),
    4: (True, PLACE % ('home|garden|mount', 'grass', 'stone'), [
        ('clang', "tone(1500,1.1,.3,'triangle',1460)", '1.2'),
        ('clang', "tone(420,.7,.22,'triangle',400);tone(1300,.4,.08,'square',1250)")]),
    5: (True, "'grass'", [SPLASH, ('hit', "tone(180,.18,.24,'square',70)"), ('hit', "tone(180,.2,.24,'square',60)")]),
    6: (True, PLACE % ('hall|yard|gate|den|belly', 'stone', 'grass'), [
        ('bell', "for(const[f,v]of[[196,.24],[392,.12],[587,.08],[831,.05]])tone(f,2.6,v,'sine',f*.995)"), KNOCK, CREAK]),
    7: (True, PLACE % ('yard|room|roofs', 'stone', 'grass'), [
        KNOCK, CREAK, ('lock', "tone(1500,.08,.14,'square',900);tone(700,.12,.12,'triangle',300,.09)"),
        ('pot', "tone(900,.15,.12,'square',300)")]),
    8: (True, PLACE % ('den', 'stone', 'sand'), [SPLASH]),
}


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


def named(page, name):
    """The chapter's own file of this name; no other chapter may use it."""
    at = set(re.findall(rf'"(?:\./)?{re.escape(name)}":"(?:\./)?(s/[^"]+)"', text(page)))
    if len(at) != 1:
        fail(f'{page.name} names {name} {len(at)} times; update this script')
    at = at.pop()
    if any(at in p.read_text(encoding='utf8') for p in folder.glob('c*.html') if p != page):
        fail(f'another chapter uses {at} too; update this script')
    return folder / at


def chapter(n, fights, ground, more):
    page = folder / f'c{n}.html'
    ui, game = named(page, 'ui.js'), named(page, 'game.js')
    if 'function foley(' in text(ui):
        return False
    names = ['boom', *re.findall(r"'(grass|stone|sand)'", ground), *(m[0] for m in more)]
    if fights:
        names += [*FIGHT, 'gong']
    table = json.dumps({k: v for k, v in SOUNDS.items() if k in names}, separators=(',', ':'))

    # The player, beside the made sounds
    player = (here / 'ios-game-foley.js').read_text(encoding='utf8').replace('FOLEY={}', 'FOLEY=' + table, 1)
    change(ui, 'const PENTA=', player + 'const PENTA=')
    change(ui, 'if(ac){noiseB=', 'if(ac){foleyLoad();noiseB=')
    if fights:
        change(ui, 'export function music(f){', "export function music(f){if(f=='battle'&&mix.state.name!=f)foley('gong');")

    # What plays them
    imports = re.findall(r"import\s*\{([^}]*)\}\s*from\s*'\./ui\.js'", text(game))
    if len(imports) != 1:
        fail(f'{game.name} imports ui.js {len(imports)} times; update this script')
    change(game, '{' + imports[0] + '}', '{' + imports[0] + ',foley}')
    change(game, STEP, f'if(!foley({ground})){{{STEP}}}')
    change(game, 'boom=(k=1)=>{', "boom=(k=1)=>{if(foley('boom',k))return;")
    for name, old, *loud in [*(FIGHT.items() if fights else ()), *more]:
        change(game, old, f"if(!foley('{name}'{''.join(',' + k for k in loud)})){{{old}}}")

    # The files, listed where the chapter and the map page look for them
    files = [f'foley-{f}{i if takes else ""}.mp3' for k, v in SOUNDS.items() if k in names
             for f, takes, _ in v for i in range(takes or 1)]
    copied.update(files)
    change(page, 'NAMES={', 'NAMES={' + ''.join(f'"{f}":"s/{f}",' for f in files))
    t = text(shell)
    a = t.index(f'{{"n":{n},"key"')
    b = t.find('{"n":', a + 1)
    b = len(t) if b < 0 else b
    want = f'"{ui.relative_to(folder).as_posix()}"'
    if t[a:b].count(want) != 1:
        fail(f'index.html lists {want} {t[a:b].count(want)} times for chapter {n}; update this script')
    ready[shell] = t[:a] + t[a:b].replace(want, ','.join([want, *(f'"s/{f}"' for f in files)])) + t[b:]
    return True


done = [n for n, c in CHAPTERS.items() if chapter(n, *c)]
if not done:
    print('ios-game-sound: already there')
    sys.exit()
for f in copied:
    shutil.copyfile(here / 'ios-game-sounds' / f, folder / 's' / f)
for f, t in ready.items():
    f.write_text(t, encoding='utf8')
print(f'ios-game-sound: {len(copied)} sounds put in chapters {", ".join(map(str, done))} of {folder}')
