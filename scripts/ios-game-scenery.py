#!/usr/bin/env python3
"""Puts better scenery in chapters 4 to 8 of the built 3D game: rocks and
mountains that broke and weathered in layers, chapter 5's farmhouse and straw
stack, chapter 6's temple, and chapter 8's rippled sand and dry sandstone.

  scripts/ios-game-scenery.py [FOLDER]     FOLDER is ios/chapter by default

Run it after ios-game-look.py; ios-game.py does both. It is all made in code, so
the game's download grows by the code alone. Every change fits or nothing is
written, and a second run changes nothing. `globalThis.HQ=false` draws the old
scenery. Nothing moves: what you bump into and stand on stays as it was.
"""
import re
import sys
from pathlib import Path

if len(sys.argv) > 2:
    sys.exit(__doc__)
here = Path(__file__).resolve().parent
folder = Path(sys.argv[1]) if len(sys.argv) == 2 else here.parent / 'ios' / 'chapter'
ready = {}  # path: its new text


def fail(why):
    sys.exit(f'ios-game-scenery: {why}')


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


def named(n, name):
    """Where chapter n keeps the file it calls name."""
    at = set(re.findall(rf'"(?:\./)?{re.escape(name)}":"(?:\./)?(s/[^"]+)"', text(folder / f'c{n}.html')))
    if len(at) != 1:
        fail(f'c{n}.html names {name} {len(at)} times; update this script')
    return folder / at.pop()


def script(name):
    return (here / f'ios-game-{name}.js').read_text(encoding='utf8')


if 'function rock8' in text(named(8, 'world.js')):
    print('ios-game-scenery: already there')
    sys.exit()
if 'export const HQ=' not in text(named(8, 'paint.js')):
    fail('run scripts/ios-game-look.py first')

# ===== Rocks and mountains
ROCKS, STRATA = script('rocks'), script('strata').strip()
for f in sorted({named(n, 'world.js') for n in range(4, 9)}):
    change(f, 'const SOFT=17;function rockGeo(s,d=5,flat=1){', ROCKS + 'const SOFT=17;function rockGeo(s,d=5,flat=1){if(P.HQ)return rock8(s,d>4?11:5,flat);')
    change(f, 'function column(s,pr,seg=52,sub=4){', 'function column(s,pr,seg=52,sub=4){if(P.HQ&&pr[0][0]==.02&&pr[0][1]==1)return peak8(s,pr);')
for f in sorted({named(n, 'paint.js') for n in range(4, 9)}):
    # moss with a ragged edge, and the layers, lines and cracks below it
    up = 'float up=smoothstep(.70+.18*(w-.5),.88+.18*(w-.5),n.y)*vC.a;'
    change(f, up, '${HQ?"float ww=w+1.3*(nz(q.xz*1.9+q.y*1.3).g-.5)+.8*(nz(q.xz*6.3+q.y*4.).g-.5);float up=smoothstep(.72+.20*(ww-.5),.84+.20*(ww-.5),n.y)*vC.a;":"' + up + '"}')
    change(f, 'vec3 a=mix(r*vC.rgb,meadow(q.xz)', STRATA + 'vec3 a=mix(r*vC.rgb,meadow(q.xz)')
    change(f, 'moss*.75', 'moss*MS')

# ===== The farmhouse of chapter 7 and what belongs in a yard, for chapters 5 and 6
VILLAGE = script('village')
KIT = VILLAGE[VILLAGE.index('// ---- the detailed farmhouse'):VILLAGE.index('// ---- water that shows its bed')] + script('yard')

# ===== Chapter 6: the temple
w = named(6, 'world.js')
change(w, '// a white wall with a tiled top',KIT.replace('GOLD7','GOLD6').replace('glow7','glow6')+'// a white wall with a tiled top')
change(w, 'export function house(par,x,z,ry,{w=5.4,d=3.8,h=2.5,thatch=0,open=0,low=0,seed=1}={}){const g','export function house(par,x,z,ry,o8={}){if(P.HQ)return house8(par,x,z,ry,{...o8,lv:2,lan:false});const{w=5.4,d=3.8,h=2.5,thatch=0,open=0,low=0,seed=1}=o8,g')
change(w, 'const wall6=(b,t,pl,x0,z0,x1,z1,h=2.5,c=PLAS)=>{const L=','const wall6=(b,t,pl,x0,z0,x1,z1,h=2.5,c=PLAS)=>{if(P.HQ)return wall8(pl,x0,z0,x1,z1,h,c);const L=')
change(w, "s=1,c='#d8472e')=>{const g=new T.Group(),b","s=1,c='#d8472e')=>{if(P.HQ){const g=lantern8(par,HX_+x,y,z,s);lamps.push(g);return g}const g=new T.Group(),b")
change(w, 'tiles(t,X,3.15,9.6,2.7,.95,.75,SLATE)','P.HQ?cap8(g,X,3.15,9.6,2.7,.95,.75):tiles(t,X,3.15,9.6,2.7,.95,.75,SLATE)')
change(w, 'tiles(t,X+x,2.36,z,1.25,.6,.45,SLATE)','P.HQ?cap8(g,X+x,2.36,z,1.25,.6,.45,.4):tiles(t,X+x,2.36,z,1.25,.6,.45,SLATE)')
change(w, 'const straw=(x,z,ry)=>{const G=new T.Group(),e=new B();','const straw=(x,z,ry)=>{const G=new T.Group(),e=new B();if(P.HQ){put8(sheaf8(),G);G.position.set(X+x,0,z);G.rotation.y=ry;g.add(G);return G}')
change(w, '.map(([x,z])=>{b.add(cyl(.30,.36,.22,8),M4(X+x,.11,z),STON)','.map(([x,z])=>{if(P.HQ)stone8(b,X+x,z);else{b.add(cyl(.30,.36,.22,8),M4(X+x,.11,z),STON)')
change(w, "M4(X+x+Math.cos(a)*.24,1.36,z+Math.sin(a)*.24),STON)}const o=","M4(X+x+Math.cos(a)*.24,1.36,z+Math.sin(a)*.24),STON)}}const o=")
change(w, ' mesh(b.geo(),P.mPlain,g,1);mesh(t.geo(),P.mPalace,g,1);lantern(g,-1.6,2.35'," if(P.HQ)put8(made(b,[[RED6,.15],[WOOD,.15],[STON,.55],['#b3b2a5',.55],['#9c9b90',.55]]),g);else mesh(b.geo(),P.mPlain,g,1);if(t.p.length)mesh(t.geo(),P.mPalace,g,1);lantern(g,-1.6,2.35")
change(w, 'lantern(g,x,3.35,z,1.25);mesh(b.geo(),P.mPlain,g,1);',"lantern(g,x,3.35,z,1.25);if(P.HQ)put8(made(b,[[WL,.35],[RD,.15],['#7d4a30',.15],[STON,.55],[WOOD,.15],['#7a3324',.20],['#3f7f78',.20],['#5a3326',.20],['#8a2c20',.20]]),g);else mesh(b.geo(),P.mPlain,g,1);")

# ===== Chapter 5: the farm at nightfall
w = named(5, 'world.js')
FARM = "const YARD=P.HQ&&(()=>{const uLamp={value:.9},WOOD=C('#7a4a30'),WOOD2=C('#5b3626'),PLAS=C('#d9c4a0'),STON=C('#a9aaa0'),GOLD5=C('#dba545'),glow5=()=>{},box=(w,h,d)=>new T.BoxGeometry(w,h,d),cyl=(a,b,h,n=14)=>new T.CylinderGeometry(a,b,h,n),lathe=(p,n=24)=>new T.LatheGeometry(p.map(q=>new T.Vector2(...q)),n);\n"+KIT.replace('GOLD7','GOLD5').replace('glow7','glow5').replace('export function','function')+"return{house8,stack8,put8,made,lathe}})();\n"
change(w, '// --- 3. the farm at nightfall ---',FARM + '// --- 3. the farm at nightfall ---')
change(w, " {const b=new B(),W=C('#d9c4a0'),K=C('#6b4632')"," if(P.HQ){YARD.house8(g,0,-11.2,0,{w:8.4,d:4.2,h:2.6,thatch:1,lv:2,open:1,seed:5});reseed(531)}\n {const b=new B(),W=C('#d9c4a0'),K=C('#6b4632')")
change(w, "  mesh(b.geo(),P.mPlain,g,1);\n  // straw:","  if(!P.HQ)mesh(b.geo(),P.mPlain,g,1);\n  // straw:")
change(w, "C('#a98347'));mesh(s.geo(),P.mPlain,g,1);","C('#a98347'));if(!P.HQ)mesh(s.geo(),P.mPlain,g,1);")
change(w, "l.add(new T.PlaneGeometry(2.1,2.1),M4(HX_-.1,1.08,z+1.13),WH).add(","if(P.HQ)l.add(new T.PlaneGeometry(1.5,2.1),M4(HX_,1.3,z+.75),WH);else l.add(new T.PlaneGeometry(2.1,2.1),M4(HX_-.1,1.08,z+1.13),WH).add(")
change(w, "for(let i=0;i<3;i++)b.add(new T.CylinderGeometry(1.0-.25*i","if(P.HQ)YARD.stack8(g,7.6,-6.6);else for(let i=0;i<3;i++)b.add(new T.CylinderGeometry(1.0-.25*i")
change(w, "b.add(new T.SphereGeometry(.55,22,16),M4(HX_-5.6,.5,-7.4,0,1,1,1),C('#7d5a48')).add(","if(P.HQ)b.add(YARD.lathe([[.01,0],[.34,.01],[.46,.16],[.56,.46],[.53,.76],[.36,1.0],[.31,1.06],[.36,1.13],[.32,1.15],[.26,1.06]],34),M4(HX_-5.6,0,-7.4),C('#7d5a48'));else b.add(new T.SphereGeometry(.55,22,16),M4(HX_-5.6,.5,-7.4,0,1,1,1),C('#7d5a48')).add(")

# ===== Chapter 8: the desert
w = named(8, 'world.js')
t = text(w)
a = t.index('const mSandL=') + len('const mSandL=')
b = t.index('`);', a) + 2
ready[w] = f"{t[:a]}P.HQ?{script('sand').strip()}:{t[a:b]}{t[b:]}"
# the same stone without moss, and with sand on top
t = text(w)
a = t.index('const boulders=(par,l,W=200)=>{')
b = t.index('};', a)
ready[w] = (t[:a] + 'const mDry=P.mRock.clone();mDry.uniforms=P.mRock.uniforms;if(P.HQ)mDry.defines={DRY:1};'
            + t[a:b].replace('P.mRock', 'mDry') + t[b:])
# the upper rocks of the pass and the sand garden reach down into the bank, where they hung on it like eggs
for upper in ('R(3.2,4.6),R(4,7)])}', 'R(3,4.6),R(4,7.5)])}'):
    t = text(w)
    if t.count(upper) != 1:
        fail(f'{w.name}: no rocks with {upper}; update this script')
    a = t.index('boulders(g,L);', t.index(upper))
    ready[w] = t[:a] + 'boulders(g,P.HQ?L.map(([x,y,z,r,h])=>y>2?[x,y-.5*h,z,r,1.5*h]:[x,y,z,r,h]):L);' + t[a + 14:]

for f, t in ready.items():
    f.write_text(t, encoding='utf8')
print(f'ios-game-scenery: put in {folder}')
