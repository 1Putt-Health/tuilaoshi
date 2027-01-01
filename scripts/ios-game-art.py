#!/usr/bin/env python3
"""Puts the new art in the built 3D game: smoother people, chapter 7's houses,
walls, pond and rice, its village well, and Pigsy's iron rake.

  scripts/ios-game-art.py ART [FOLDER]     FOLDER is ios/chapter by default

ART holds the finished models (PERSON.js, PERSON.jpg and their painted faces,
prop-NAME.js and .jpg). They stay out of git like the game itself. Run it after
ios-game-look.py; ios-game.py does both when its ART variable names the folder.
Every change fits or nothing is written, and a second run changes nothing.

The people take the place of the old ones, so `globalThis.HQ=false` draws the
old houses but not the old people.
"""
import re
import shutil
import sys
from pathlib import Path

if len(sys.argv) not in (2, 3):
    sys.exit(__doc__)
here = Path(__file__).resolve().parent
art = Path(sys.argv[1])
folder = Path(sys.argv[2]) if len(sys.argv) == 3 else here.parent / 'ios' / 'chapter'
ready = {}   # path: its new text
copies = {}  # path in the game: the file in ART that goes there


def fail(why):
    sys.exit(f'ios-game-art: {why}')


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


def between(f, start, end, new):
    """new takes the place of what stands between start and the next end."""
    t = text(f)
    if t.count(start) != 1 or end not in t[t.index(start):]:
        fail(f'{f.name}: no "{start}"; update this script')
    a = t.index(start) + len(start)
    ready[f] = t[:a] + new + t[t.index(end, a):]


def page(n):
    return folder / f'c{n}.html'


def named(n, name):
    """Where chapter n keeps the file it calls name."""
    at = set(re.findall(rf'"(?:\./)?{re.escape(name)}":"(?:\./)?(s/[^"]+)"', text(page(n))))
    if len(at) != 1:
        fail(f'c{n}.html names {name} {len(at)} times; update this script')
    return at.pop()


def put(chapters, name, file):
    """The file from ART takes the place of what these chapters call name. It
    gets a name of its own when other chapters still use the old one."""
    if not (art / file).is_file():
        fail(f'no {file} in {art}')
    for at in {named(n, name) for n in chapters}:
        others = [p for p in folder.glob('c*.html') if at in text(p) and int(p.stem[1:]) not in chapters]
        to = at
        if others:
            to = 's/' + file.replace('.', '.art.', 1)
            for n in chapters:
                if at in text(page(n)):
                    ready[page(n)] = text(page(n)).replace(at, to)
                    listed(n, at, to)
        copies[folder / to] = art / file


def listed(n, old, new):
    """The map page lists every chapter's files; keep the list true."""
    f = folder / 'index.html'
    t = text(f)
    a = t.index(f'{{"n":{n},"key"')
    b = t.find('{"n":', a + 1)
    b = len(t) if b < 0 else b
    part = t[a:b]
    want = f'"{old}"'
    if part.count(want) != 1:
        fail(f'index.html lists {old} {part.count(want)} times for chapter {n}; update this script')
    ready[f] = t[:a] + part.replace(want, f'"{new}"' if isinstance(new, str) else ','.join([want, *(f'"{x}"' for x in new)])) + t[b:]


def add(n, names):
    """New files for chapter n."""
    for name in names:
        copies[folder / 's' / name] = art / name
    change(page(n), 'NAMES={', 'NAMES={' + ''.join(f'"{x}":"s/{x}",' for x in names if not x.endswith('.js')))
    listed(n, named(n, 'world.js'), [f's/{x}' for x in names])


def body(chapters, module, picture, name):
    put(chapters, module, f'{name}.js')
    put(chapters, picture, f'{name}.jpg')


if 'house8' in text(folder / named(7, 'world.js')):
    print('ios-game-art: already there')
    sys.exit()
if 'export const HQ=' not in text(folder / named(7, 'paint.js')):
    fail('run scripts/ios-game-look.py first')

# ===== The people
body([5, 6, 7, 8], 'shifu.js', 'shifu.jpg', 'tang-monk')
body([5, 6, 8], 'guanyin.js', 'guanyin.jpg', 'guanyin')
put([5], 'guanyin-old.jpg', 'guanyin-old.jpg')  # Guanyin dressed as the old lady
body([6], 'abbot.js', 'abbot.jpg', 'abbot')
put([6], 'faces-abbot.jpg', 'abbot-faces.jpg')
put([6], 'faces-abbot-a.jpg', 'abbot-faces-a.jpg')
body([6], 'monk.js', 'monk.jpg', 'monk')
put([6], 'faces-monk.jpg', 'monk-faces.jpg')
put([6], 'faces-monk-a.jpg', 'monk-faces-a.jpg')
body([6], 'fisher.js', 'fisher.jpg', 'fisher')
# the old man's body was the teacher's; now it is his own
body([4, 5, 8], 'teacher.js', 'laoren.jpg', 'old-man')
put([4, 5, 8], 'faces-lr.jpg', 'old-man-faces.jpg')
put([4, 5, 8], 'faces-t-a.jpg', 'old-man-faces-a.jpg')
# heaven's court: one official in four robes, and the emperor
put([3], 'guan.js', 'official.js')
put([3], 'emperor.js', 'emperor.js')
for old, new in [('guan', 'official'), ('guan-red', 'official-red'), ('guan-green', 'official-green'), ('guan-plum', 'official-plum'),
                 ('faces-g', 'official-faces'), ('emperor', 'emperor'), ('faces-e', 'emperor-faces')]:
    put([3], f'{old}.ktx2', f'{new}.ktx2')
    put([3], f'{old}.jpg', f'{new}.jpg')
put([3], 'faces-g-a.jpg', 'official-faces-a.jpg')
put([3], 'faces-e-a.jpg', 'emperor-faces-a.jpg')

# The family in chapter 7, each with nine painted faces. Everybody with a new
# sheet talks with the open mouth of cell 6, not the worried one of cell 2.
for name in ('farmer', 'seller', 'lady'):
    body([7], f'{name}.js', f'{name}.jpg', name)
    put([7], f'faces-{name}.jpg', f'{name}-faces.jpg')
    put([7], f'faces-{name}-a.jpg', f'{name}-faces-a.jpg')
g = folder / named(7, 'game.js')
between(g, 'const FACE7={', '"monk":{', (
    '"farmer":{"c":[1.105,.18,.03],"ms":[.5,.715,1,.21],"mo":[.5,.705,.115,.95],"mz":[.5,.755,.29,.105]},'
    '"seller":{"c":[1.087,.20,.03],"ms":[.46,.675,1,.19],"mo":[.46,.66,.105,.95],"mz":[.46,.70,.27,.10]},'
    '"lady":{"c":[1.10,.17,.03],"ms":[.507,.685,1,.115],"mo":[.507,.675,.10,.95],"mz":[.507,.715,.17,.085]},'))
change(g, '...people.mouthAt({ms:q.ms,mo:q.mo,mz:q.mz})};const a=new Actor(K,{size})', '...people.mouthAt({ms:q.ms,mo:q.mo,mz:q.mz}),open:{value:6}};const a=new Actor(K,{size})')
for f in {folder / named(n, 'people.js') for n in (7, 8)}:
    change(f, 'export function say(a,f,at,open=2){', 'export function say(a,f,at,open=a.k.face?.open?.value??2){')

# The warriors: the demon king, the giant, the bear, the king of the wind with
# his rats, Sandy, the thief and the soldiers. WARRIOR is where the painted
# face sits on the head and where its mouth is.
WARRIOR = {
    'demon-king': ([2], '1.082,.27,.02', '1.087,.163,.02',
                   '{ms:[.505,.68,1,.20],mo:[.505,.625,.125,.95],mz:[.5,.69,.25,.13],alt:{4:[.5,.60,.20,.70],5:[.5,.62,.155,.85],8:[.5,.645,.12,.95]}}'),
    'giant': ([4, 5], '1.082,.27,.02', '1.1061,.164,.02',
              '{ms:[.51,.645,1,.27],mo:[.51,.615,.175,.95],mz:[.51,.69,.32,.15],alt:{4:[.51,.60,.255,.70],5:[.5,.59,.25,.70],8:[.505,.64,.11,.95]}}'),
    'bear': ([6], '1.095,.34,.03', '1.1044,.283,.03',
             '{ms:[.505,.622,1,.18],mo:[.505,.60,.11,.95],mz:[.505,.70,.22,.17],alt:{4:[.505,.565,.31,.60],5:[.505,.575,.19,.90],8:[.505,.60,.10,.95]}}'),
}
for name, (chapters, was, sits, mouth) in WARRIOR.items():
    body(chapters, 'demon.js', 'demon.jpg', name)
    put(chapters, 'faces4.jpg', f'{name}-faces.jpg')
    put(chapters, 'faces4-a.jpg', f'{name}-faces-a.jpg')
    for f in {folder / named(n, 'people.js') for n in chapters}:
        change(f, f'[{was}]', f'[{sits}]')
        t = text(f)
        end = t.index('];\n// another open mouth')
        ready[f] = t[:t.rindex('\n', 0, end) + 1] + '  ' + mouth + t[end:]
for old, name in (('wind', 'wind-demon'), ('sandy', 'sandy')):
    body([8], f'{old}.js', f'{old}.jpg', name)
    put([8], f'faces-{old}.jpg', f'{name}-faces.jpg')
    put([8], f'faces-{old}-a.jpg', f'{name}-faces-a.jpg')
g = folder / named(8, 'game.js')
between(g, 'KIN8={', '};\n', (
    '"wind":{"c":[1.0518,.294,.03],"ms":[.5,.765,1,.22],"mo":[.5,.745,.125,.95],"mz":[.5,.78,.30,.13],"alt":{"4":[.5,.68,.22,.75],"5":[.5,.72,.17,.90],"8":[.51,.745,.12,.95]}},'
    '"sandy":{"c":[1.1028,.206,.03],"ms":[.5,.67,1,.22],"mo":[.5,.645,.11,.95],"mz":[.5,.71,.28,.14],"alt":{"4":[.5,.63,.20,.75],"5":[.5,.62,.18,.80],"8":[.5,.66,.09,.95]}}'))
change(g, 'lips:q,...people.mouthAt(q)}', 'lips:q,...people.mouthAt(q),open:{value:6}}')
body([5], 'thief.js', 'thief.jpg', 'thief')
put([5], 'thief-faces.jpg', 'thief-faces.jpg')
put([5], 'thief-faces-a.jpg', 'thief-faces-a.jpg')
between(folder / named(5, 'game.js'), 'thief:{c:', '};', '[1.0611,.253,.03],l:{ms:[.5,.69,1,.27],mo:[.5,.645,.165,.90],mz:[.5,.715,.31,.14]}}')
put([3, 4, 6], 'soldier.js', 'soldier.js')
put([3, 4, 6], 'soldier.jpg', 'soldier.jpg')
put([3], 'soldier.ktx2', 'soldier.ktx2')

# Pigsy the warrior. His painted cells are larger, and reach from brow to beard.
body([7, 8], 'demon.js', 'demon.jpg', 'pigsy')
put([7, 8], 'faces4.jpg', 'pigsy-faces.jpg')
put([7, 8], 'faces4-a.jpg', 'pigsy-faces-a.jpg')
RAKE = (here / 'ios-game-rake.js').read_text(encoding='utf8').strip()
for f in {folder / named(n, 'people.js') for n in (7, 8)}:
    change(f, '[1.0059,.40,.03]', '[.96,.46,.03]')
    change(f, '{ms:[.5,.615,1.30,.22],mo:[.5,.637,.118,.95],mz:[.5,.70,-.44,.26],alt:{4:[.5,.615,.268,.62],5:[.5,.590,.288,.60],8:[.5,.665,.150,.85]}}',
           '{ms:[.5,.575,1,.20],mo:[.5,.572,.105,.95],mz:[.5,.67,-.32,.20],alt:{4:[.5,.570,.195,.62],5:[.5,.565,.120,.85],8:[.5,.572,.095,.95]}}')
for f in {folder / named(n, 'paint.js') for n in (7, 8)}:
    change(f, 'q.y-=sh>0.?.05:0.;', 'q.y-=sh>0.?.015:0.;')
for n, start in ((7, 'DE.sword.geometry='), (8, 'const rakeG=')):
    f = folder / named(n, 'game.js')
    t = text(f)
    end = 'return b.geo()})()'
    if t.count(start) != 1 or end not in t[t.index(start):]:
        fail(f'{f.name}: no rake; update this script')
    a = t.index(start) + len(start)
    b = t.index(end, a) + len(end)
    ready[f] = f'{t[:a]}P.HQ?{RAKE}:{t[a:b]}{t[b:]}'

# ===== Chapter 7: the village, the locked yard, the road and the roofs
w = folder / named(7, 'world.js')
VILLAGE = (here / 'ios-game-village.js').read_text(encoding='utf8')
change(w, '// a white wall with a tiled top', VILLAGE + '// a white wall with a tiled top')
change(w, 'export function house(par,x,z,ry,{w=5.4,d=3.8,h=2.5,thatch=0,open=0,low=0,seed=1}={}){const g',
       'export function house(par,x,z,ry,o8={}){if(P.HQ)return house8(par,x,z,ry,o8);const{w=5.4,d=3.8,h=2.5,thatch=0,open=0,low=0,seed=1}=o8,g')
# how finely each house is made: the one you visit most, the yard's less, those you pass least
change(w, 'pl.house=house(g,-7.0,-6.8,.72,{seed:11,', 'pl.house=house(g,-7.0,-6.8,.72,{seed:11,lv:2,')
change(w, 'seed:20+i,low:1}', 'seed:20+i,low:1,lv:1}')
change(w, 'seed:30+u*90|0,thatch:th,low:1,', 'seed:30+u*90|0,thatch:th,low:1,lv:1,rv:0,')
change(w, 'seed:40+i,thatch:0,low:1}', 'seed:40+i,thatch:0,low:1,rv:1,rs:.6}')
change(w, 'tiles(t,X+x,2.3,z,1.75,1.25,.8,THAT,1)', 'P.HQ?shade8(g,X+x,2.3,z,1.75,1.25,.8):tiles(t,X+x,2.3,z,1.75,1.25,.8,THAT,1)')
change(w, 'const wall7=(b,t,pl,x0,z0,x1,z1,h=2.5,c=PLAS)=>{const L=',
       'const wall7=(b,t,pl,x0,z0,x1,z1,h=2.5,c=PLAS)=>{if(P.HQ)return wall8(pl,x0,z0,x1,z1,h,c);const L=')
change(w, "s=1,c='#d8472e')=>{const g=new T.Group(),b",
       "s=1,c='#d8472e')=>{if(P.HQ){const g=lantern8(par,HX_+x,y,z,s);lamps.push(g);return g}const g=new T.Group(),b")
# the pond: the same place and size, with stones round it and the sky in it
change(w, 'mesh(w.geo(),mPaddy,g);', 'if(P.HQ){pond8(pl,1.5,-8.8,2.9,1.45);for(let i=0;i<w.c.length;i++)if(i%4<3)w.c[i]=.55}mesh(w.geo(),P.HQ?mPond:mPaddy,g);')
# rice stands closer, in clumps
change(w, 'for(let k=0;k<3;k++)for(let a=.07;a<.65;a+=.55/r0)', 'for(let k=0;k<3;k++)for(let a=.07;a<.65;a+=(P.HQ?.27:.55)/r0)')
RICE = "many(tq.geo(1),P.mTuft,l,g,0,0,200,200)}\n const T_=planter(pl,gy);for(const[k,x,z,s]of[['great',-11.6"
change(w, RICE, 'if(P.HQ)many(rice8,P.mPlain,l.map((m,i)=>m.clone().multiply(M4(0,0,0,i*1.7,1.25,1.05,1.25))),g,0,0,200,200);else ' + RICE)
# the well: a model of its own, and the water in it
change(w, '{const b=new B(),t=new B(),wx=4.2,wz=2.8;for(',
       "if(P.HQ){const wx=4.2,wz=2.8,b=new B();b.add(new T.CircleGeometry(.62,24).rotateX(-Math.PI/2),M4(X+wx,.30,wz),C('#1d3138'));mesh(b.geo(),P.mPlain,g);"
       "prop8(g,'well',X+wx,0,wz,-.25);pl.posts.push({x:X+wx,z:wz,r:1.0});pl.well=V3(X+wx,0,wz)}else{const b=new B(),t=new B(),wx=4.2,wz=2.8;for(")
LOAD = "const w=await import('./world.js'),{scene,outside,deep,inside,casters,B,M4,mesh}=w;"
change(folder / named(7, 'game.js'), LOAD, LOAD + 'await w.loadProps(ld);')
add(7, ['prop-well.js', 'prop-well.jpg'])

for f, t in ready.items():
    f.write_text(t, encoding='utf8')
for to, f in copies.items():
    shutil.copyfile(f, to)
print(f'ios-game-art: {len(copies)} files put in {folder}')
