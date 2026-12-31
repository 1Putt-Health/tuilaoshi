#!/usr/bin/env python3
"""Gives the built 3D game its clean look: plain colours, one soft step of
light, rounder stones, fuller grass, steps that hold the ground, no ink lines.

  scripts/ios-game-look.py [FOLDER]     default: ios/chapter

scripts/ios-game.py runs this on every game it packs. Run it by hand on a game
packed before it existed, or before part 2 did; a second run changes nothing. It edits the built
pages, since the game's source isn't in this repo: every edit names the text it
replaces, and one that doesn't fit stops the script before any file is written.
In a browser, `globalThis.HQ=false` before the game loads draws the old look.
"""
import sys
from pathlib import Path

folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'ios' / 'chapter'
ready = {}  # path: its new text
skip = False  # the game has this part already


def change(name, edits):
    """Makes the edits in every chapter's copy of s/name.*.js. An edit is
    (old, new), or a list of them when the chapters differ: one must fit."""
    if skip:
        return
    files = sorted(folder.glob(f's/{name}.*.js'))
    if not files:
        sys.exit(f'ios-game-look: no s/{name}.*.js in {folder}')
    for f in files:
        text = ready.get(f) or f.read_text(encoding='utf8')
        for edit in edits:
            if callable(edit):
                text = edit(text, f.name)
                continue
            fits = [(old, new) for old, new in (edit if isinstance(edit, list) else [edit]) if text.count(old) == 1]
            if len(fits) != 1:
                old = (edit[0] if isinstance(edit, list) else edit)[0]
                sys.exit(f'ios-game-look: {f.name}: {len(fits)} edits fit where one should: "{old[:80]}"; update this script')
            text = text.replace(*fits[0])
        ready[f] = text


def has(name, mark):
    files = list(folder.glob(f's/{name}.*.js'))
    return bool(files) and all(mark in f.read_text(encoding='utf8') for f in files)


# ===== Part 1: light, ground, grass, stones, steps; Monkey King and the scribe
skip = has('paint', 'export const HQ=')
# ---------- paint
SMOOTH='''
export const HQ=globalThis.HQ!==false,GPU={};
// the ground's own colour at a place, lit the way the meadow is: grass roots and the feet of stones start from it
const FOOT=`vec3 foot(vec2 p,float l){vec3 a=meadow(p);return a*1.12*mix(uShade,uLit*1.08,l)+a*uLit*.20*(1.-l);}float under(vec2 p){return texture(uHt,((p-vec2(${GX}.,${GZ}.))*2.+.5)/vec2(${FW}.,${FH}.)).r;}
// relief from the painting itself: dark strokes sink, light ones stand up
vec3 relief(vec3 n,float h,float k){vec3 X=dFdx(vW),Y=dFdy(vW),r1=cross(Y,n),r2=cross(n,X);float d=dot(X,r1);vec3 g=sign(d)*(dFdx(h)*r1+dFdy(h)*r2);return normalize(abs(d)*n-k*g+1e-9);}
`;
'''
SEA='if(uSea>.5){g=mix(vec3(.30,.60,.50),vec3(.62,.78,.48),nz(vB.xz*.3).g+h*.25-.1)*.95;r=g*mix(uShade,uLit*1.08,s);}'
grass_new=r'''export const mGrass=HQ?mat(`float h=vC.r,s=shd(vec3(vB.x,vB.y+.05+.10*h,vB.z),1.5)*cloudS(vB.xz);vec3 g=meadow(vB.xz),r=foot(vB.xz,s);if(uSea>.5){g=mix(vec3(.30,.60,.50),vec3(.62,.78,.48),nz(vB.xz*.3).g+h*.25-.1)*.95;r=g*mix(uShade,uLit*1.08,s);}
 // round across the blade, dark in the thicket, warm and thin at the tip where the sun comes through
 vec3 sd=normalize(vSide+1e-5),nn=normalize(vec3(0.,1.,0.)*1.1+sd*vUv.x*.8);float l=smoothstep(-.2,.75,dot(nn,uSun))*s;vec3 tone=mix(vec3(.95,1.01,.93),vec3(1.07,1.03,.87),vR);
 vec3 c=g*tone*1.12*mix(uShade*1.08,uLit*1.12,.18+.82*l);float bk=.35+.65*pow(max(dot(normalize(vW-uEye),uSun),0.),1.5);c+=g*uLit*vec3(1.02,.92,.52)*(.18+.30*vB.w)*h*h*s*bk;
 c=mix(r*mix(.96,1.,smoothstep(9.,22.,distance(vW,uEye))),c,smoothstep(.06,.75,h)*mix(1.,.30,smoothstep(5.,20.,distance(vW,uEye))));o=vec4(haze(c,vW),1.);`,{side:T.DoubleSide,head:FOOT+'in vec4 vB;in vec3 vSide;in float vR;',vhead:'out vec4 vB;out vec3 vSide;out float vR;in vec4 at;',
 vpre:GRASSV.replace('smoothstep(.30,.46,dn+at.w*.12)','smoothstep(.27,.40,dn+at.w*.12)').replace('p*=sc;','p*=sc*vec3(1.,.90,1.);vec3 sw=vec3(mat2(cs,sn,-sn,cs)*n.xz,0.).xzy;vSide=sw;vR=fract(at.w*7.3+col.g*3.);{float D=distance(vec3(b.x,h0,b.y),cameraPosition);p+=sw*max(.0088*min(sc,1.3),D*.00095)*step(.001,sc);}n=vec3(0,1,0);')}):mat('''

HAIR=r'''// --- clean shapes, plain colours, one soft step of light ---
// the light: a lit side, a cool side, one soft step between them, a rim where the sun comes round. FACE keeps shadows of hair soft on a face
const CEL=`float s=FACES;float nl=dot(n,uSun),l=smoothstep(-.05,.15,nl)*smoothstep(.15,.80,s);vec3 v=normalize(uEye-vW);l=max(l,min(.80,mix(.44,.66,uCave)+.34*uRim)*smoothstep(-.10,.45,dot(n,normalize(v+vec3(.25,.7,0.)))));
vec3 c=a*mix(uShade*1.42+.06,uLit*1.10,l);c+=a*vec3(.26,.07,.0)*l*(1.-l);c+=a*uLit*.09*smoothstep(.50,.72,nl)*s+a*vec3(.16,.09,.02)*(1.-l)*smoothstep(.0,.2,a.r-a.b);float f=1.-max(dot(n,v),0.);
float rim=smoothstep(.60,.72,f)*smoothstep(-.30,.30,dot(n,normalize(uSun+vec3(0.,.5,0.))))*mix(.35,1.,s);c+=(a*.85+.16)*uLit*vec3(1.,.93,.76)*rim*.46;c+=(a*.8+.25)*uLit*uRim*.55*smoothstep(.50,.86,f)*smoothstep(-.35,.45,n.y+.35*n.x);c*=1.+max(uRim-1.5,0.)*1.4;`;
// the painting without its brush noise: small differences give way to the plain colour under them, real edges stay
export const clean=(x,part)=>{if(!HQ)return x;x.fragmentShader=x.fragmentShader.replace('void main(){','in vec4 vP;void main(){');x.vertexShader=x.vertexShader.replace('void main(){','in vec4 plain;out vec4 vP;void main(){vP=plain;');
 x.fragmentShader=x.fragmentShader.replace('texture(uMap,vUv).rgb;','texture(uMap,vUv).rgb;{vec3 t=a,q=vP.rgb;float d=length(t-q);a=mix(q,t,max(smoothstep(.16,.34,d)*(1.-vP.a),0.));}');x.fragmentShader=x.fragmentShader.replace('o=vec4(haze(c,vW),1.);','if(vP.a>.3&&dot(vP.rgb,vec3(.33))<.26){float hb=dot(n,normalize(v+normalize(uSun)+vec3(0.,1.1,0.)));c+=uLit*vec3(.20,.15,.12)*smoothstep(.90,.95,hb)*vP.a*mix(.5,1.,s);}o=vec4(haze(c,vW),1.);');return x};
// the shape without its dents: neighbours pull each point and each normal a little their way; the rim where two parts meet stays put
export function tidy(p,map,o={}){if(p.tidy||!HQ)return p;p.tidy=1;const g=p.g,A=g.attributes,pos=A.position.array,nor=A.normal.array,n=A.position.count,ix=g.index.array,id=new Int32Array(n),at=new Map();let m=0;
 for(let i=0;i<n;i++){const k=Math.round(p.rest[i*3]*2e4)+','+Math.round(p.rest[i*3+1]*2e4)+','+Math.round(p.rest[i*3+2]*2e4);let j=at.get(k);if(j===undefined)at.set(k,j=m++);id[i]=j}
 const nb=Array.from({length:m},()=>new Set()),ed=new Map();for(let t=0;t<ix.length;t+=3)for(let e=0;e<3;e++){const a=id[ix[t+e]],b=id[ix[t+(e+1)%3]];if(a==b)continue;nb[a].add(b);nb[b].add(a);const k=a<b?a*m+b:b*m+a;ed.set(k,(ed.get(k)||0)+1)}
 const lock=new Uint8Array(m);for(const[k,c]of ed)if(c==1){lock[Math.floor(k/m)]=1;lock[k%m]=1}const st=new Int32Array(m+1),L=[];nb.forEach((s,i)=>{for(const j of s)L.push(j);st[i+1]=L.length});
 const X=new Float32Array(m*3),N=new Float32Array(m*3),C=new Float32Array(m*3);for(let i=0;i<n;i++){const j=id[i]*3;for(let k=0;k<3;k++){X[j+k]=p.rest[i*3+k];N[j+k]+=nor[i*3+k]}}
 const Y=new Float32Array(m*3),pull=(V,w,keep)=>{for(let i=0;i<m;i++){const a=st[i],b=st[i+1];for(let k=0;k<3;k++){if(a==b||keep&&lock[i]){Y[i*3+k]=V[i*3+k];continue}let s=0;for(let e=a;e<b;e++)s+=V[L[e]*3+k];Y[i*3+k]=V[i*3+k]+w*(s/(b-a)-V[i*3+k])}}V.set(Y)},unit=V=>{for(let i=0;i<m*3;i+=3){const l=Math.hypot(V[i],V[i+1],V[i+2])||1;V[i]/=l;V[i+1]/=l;V[i+2]/=l}};
 // plain colours, read from the painting at every point
 const raw=bake(g,map,n),cnt=new Float32Array(m);for(let i=0;i<n;i++){const j=id[i];cnt[j]++;for(let k=0;k<3;k++)C[j*3+k]+=raw[i*4+k]/255}for(let j=0;j<m;j++)for(let k=0;k<3;k++)C[j*3+k]/=cnt[j]||1;
 const F=new Float32Array(m);for(let j=0;j<m;j++)F[j]=o.fur?o.fur(C[j*3],C[j*3+1],C[j*3+2],X[j*3+1]):0;for(let z=0;z<3;z++){const G=F.slice();for(let i=0;i<m;i++){let s=0;for(let e=st[i];e<st[i+1];e++)s+=G[L[e]];F[i]=G[i]*.5+.5*s/(st[i+1]-st[i]||1)}}
 for(let z=0;z<(o.paint??14);z++){for(let i=0;i<m;i++){let W=1,r=[C[i*3],C[i*3+1],C[i*3+2]];const q=r.slice(),sg=.09+.30*F[i];for(let e=st[i];e<st[i+1];e++){const j=L[e]*3,d=(C[j]-q[0])**2+(C[j+1]-q[1])**2+(C[j+2]-q[2])**2,w=Math.exp(-d/(sg*sg));W+=w;r[0]+=C[j]*w;r[1]+=C[j+1]*w;r[2]+=C[j+2]*w}Y[i*3]=r[0]/W;Y[i*3+1]=r[1]/W;Y[i*3+2]=r[2]/W}C.set(Y)}
 for(let z=0;z<(o.shape??4);z++){pull(X,.55,1);pull(X,-.57,1)}
 // fur is lit as one soft mass, the rest keeps its form
 if(o.fresh!==0){N.fill(0);for(let t=0;t<ix.length;t+=3){const a=id[ix[t]]*3,b=id[ix[t+1]]*3,c=id[ix[t+2]]*3,ux=X[b]-X[a],uy=X[b+1]-X[a+1],uz=X[b+2]-X[a+2],vx=X[c]-X[a],vy=X[c+1]-X[a+1],vz=X[c+2]-X[a+2],x=uy*vz-uz*vy,y=uz*vx-ux*vz,z=ux*vy-uy*vx;for(const q of[a,b,c]){N[q]+=x;N[q+1]+=y;N[q+2]+=z}}}unit(N);const N0=N.slice();for(let z=0;z<(o.soft??3);z++)pull(N,.5);unit(N);const N1=N.slice();for(let z=0;z<(o.mass??0);z++){pull(N,.7);if(z%6==5)unit(N)}unit(N);
 if(o.mass){const S=X.slice();for(let z=0;z<14;z++)pull(S,.7);const h=new Float32Array(m);for(let i=0;i<m;i++){const q=i*3;h[i]=(X[q]-S[q])*N[q]+(X[q+1]-S[q+1])*N[q+1]+(X[q+2]-S[q+2])*N[q+2]}for(let i=0;i<m;i++){const k=Math.max(-1,Math.min(1,h[i]/.022))*F[i]*(o.tips??1),q=i*3;C[q]*=1+.13*k;C[q+1]*=1+.17*k;C[q+2]*=1+.20*k}}
 const pl=new Uint8Array(n*4);for(let i=0;i<n;i++){const j=id[i],q=j*3,f=F[j]*(o.mass?1:0);let a=[0,0,0];for(let k=0;k<3;k++){const v=N1[q+k]*(1-f)+N[q+k]*f;a[k]=lock[j]?nor[i*3+k]*.7+v*.3:v}const l=Math.hypot(...a)||1;for(let k=0;k<3;k++){nor[i*3+k]=p.nor0[i*3+k]=a[k]/l;pos[i*3+k]=p.rest[i*3+k]=X[q+k];pl[i*4+k]=Math.max(0,Math.min(255,C[q+k]*255))}pl[i*4+3]=F[j]*(o.flat??1)*255}
 const P_=new T.BufferAttribute(pl,4,true);for(const h of[p.g,p.far,p.tiny,p.kf,p.kt])h?.setAttribute('plain',P_);A.position.needsUpdate=A.normal.needsUpdate=true;return p}
function bake(g,map,n){const W=256,H=Math.ceil(n/W),t=new T.WebGLRenderTarget(W,H,{depthBuffer:false}),q=new T.BufferGeometry(),i=new Float32Array(n*3);for(let k=0;k<n;k++){i[k*3]=(k%W+.5)/W*2-1;i[k*3+1]=(Math.floor(k/W)+.5)/H*2-1}q.setAttribute('position',new T.BufferAttribute(i,3));q.setAttribute('uv',g.attributes.uv);
 const m=new T.RawShaderMaterial({glslVersion:T.GLSL3,depthTest:false,depthWrite:false,uniforms:{m:{value:map}},vertexShader:'precision highp float;in vec3 position;in vec2 uv;out vec2 u;void main(){u=uv;gl_PointSize=1.;gl_Position=vec4(position,1.);}',fragmentShader:'precision highp float;uniform sampler2D m;in vec2 u;out vec4 o;void main(){o=vec4(textureLod(m,u,1.5).rgb,1.);}'}),s=new T.Scene(),p=new T.Points(q,m);p.frustumCulled=false;s.add(p);const GLR=GPU.r,old=GLR.getRenderTarget(),ac=GLR.autoClear;GLR.setRenderTarget(t);GLR.autoClear=true;GLR.render(s,new T.Camera());const b=new Uint8Array(W*H*4);GLR.readRenderTargetPixels(t,0,0,W,H,b);GLR.setRenderTarget(old);GLR.autoClear=ac;t.dispose();q.dispose();m.dispose();return b}
'''


def grass(text, name):
    """The old blades stay for HQ=false; the new ones reuse their place and wind."""
    try:
        i = text.index('export const mGrass=mat(`')
        j = text.index(' vpre:`vec2 b=mod(at.xy', i)
        k = text.index('});\n', j)
    except ValueError:
        sys.exit(f'ios-game-look: {name}: no grass; update this script')
    place = text[j + 6:k]
    for need in ('smoothstep(.30,.46,dn+at.w*.12)', 'p*=sc;'):
        if place.count(need) != 1:
            sys.exit(f'ios-game-look: {name}: the grass has changed ("{need}"); update this script')
    old = text[i:k + 4]
    new = grass_new if 'uSea' in place else grass_new.replace(SEA, '')
    if 'uGrs' in place:  # chapter 5 says where grass grows, place by place
        new = new.replace("in vec4 at;',", "in vec4 at;uniform float uGrs;',uniforms:{uGrs:GRS},", 1)
    return text.replace(old, f'const GRASSV={place};\n' + new + old[len('export const mGrass=mat('):].replace(place, 'GRASSV'))


def rim(text, name):
    """Only chapter 1 has the uRim light."""
    return text if 'uniform float uHero,uRim;' in text else text.replace(HAIR_, HAIR_.replace('uRim', '0.')).replace('mix(.44,.66,uCave)', 'max(mix(.44,.66,uCave),.72*uSea)' if 'uSea' in text else 'mix(.44,.66,uCave)')


def painted(text, name):
    """Fish, tools and the gate borrow the stones' drawing by editing its text;
    they keep the text those edits were written for."""
    old = (folder / 's' / name).read_text(encoding='utf8')
    i = old.find('const PROP=`')
    if i < 0:
        return text
    text = text.replace('const PROP=`', 'const PAINTED=' + old[i + 11:old.index('`;', i) + 2] + 'const PROP=`')
    for use in ("PROP.replace('texture(uSet,vUv)','t')", "PROP.replace('uSet','uGateT')"):
        if use not in text:
            sys.exit(f'ios-game-look: {name}: "{use}" is gone; update this script')
        text = text.replace(use, use.replace('PROP', 'PAINTED'))
    return text


HAIR_=HAIR.replace('const CEL','export const CEL')
change('paint',[grass,
 [(p,SMOOTH+p) for p in ("export const paper=[[],[]];","export const paper=[];")],
 [('vec3 a=texture(uSet,vUv).rgb*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?1.:cloudS(vW.xz));float l=smoothstep(-.04,.20,dot(n,uSun)+(w-.5)*.22)*s;','${HQ?"vec3 a=textureLod(uSet,vUv,max(3.2,.5*log2(max(dot(dFdx(vUv),dFdx(vUv)),dot(dFdy(vUv),dFdy(vUv)))*4194304.+1.))).rgb,tx=texture(uSet,vUv).rgb;a=mix(a,tx,smoothstep(.16,.36,length(tx-a))*.85+.10)*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?1.:cloudS(vW.xz));float l=smoothstep(-.05,.15,dot(n,uSun)+(w-.5)*.10)*s;":"vec3 a=texture(uSet,vUv).rgb*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?1.:cloudS(vW.xz));float l=smoothstep(-.04,.20,dot(n,uSun)+(w-.5)*.22)*s;"}'),  # chapters 1 and 3
  ('vec3 a=texture(uSet,vUv).rgb*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?mix(1.,caus(vW.xz+vW.y*.3),.55):cloudS(vW.xz+vW.y*.3*uSea));float l=smoothstep(-.04,.20,dot(n,uSun)+(w-.5)*.22)*s;','${HQ?"vec3 a=textureLod(uSet,vUv,max(3.2,.5*log2(max(dot(dFdx(vUv),dFdx(vUv)),dot(dFdy(vUv),dFdy(vUv)))*4194304.+1.))).rgb,tx=texture(uSet,vUv).rgb;a=mix(a,tx,smoothstep(.16,.36,length(tx-a))*.85+.10)*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?mix(1.,caus(vW.xz+vW.y*.3),.55):cloudS(vW.xz+vW.y*.3*uSea));float l=smoothstep(-.05,.15,dot(n,uSun)+(w-.5)*.10)*s;":"vec3 a=texture(uSet,vUv).rgb*mix(vec3(1.),vC.rgb,.6);float w=nz(vW.xz*.7+vW.y*.5).g;float s=shd(vW+n*.10,2.)*(uCave>.5?mix(1.,caus(vW.xz+vW.y*.3),.55):cloudS(vW.xz+vW.y*.3*uSea));float l=smoothstep(-.04,.20,dot(n,uSun)+(w-.5)*.22)*s;"}')],
 [('c+=uLit*.16*pow(f,3.)*s;o=vec4(haze(c,vW),1.);`);\n// painted peaks','c+=uLit*.16*pow(f,3.)*s;${HQ?"c+=(a*.8+.12)*uLit*smoothstep(.62,.76,f)*smoothstep(-.1,.4,n.y)*s*.30;if(uCave<.5&&vW.x<300.){float e=vW.y-under(vW.xz)+.10*(w-.5);c*=mix(.70,1.,smoothstep(-.05,.60,e));c=mix(foot(vW.xz,cloudS(vW.xz)*s)*.86,c,smoothstep(.01,.17,e+.10*(nz(vW.xz*5.+vW.y*4.).b-.5)));}":""}o=vec4(haze(c,vW),1.);`,HQ?{head:FOOT}:{});\n// painted peaks'),
  ('c+=uLit*.16*pow(f,3.)*s;o=vec4(haze(c,vW),1.);`;export const mProp=mat(PROP);\n// painted peaks','c+=uLit*.16*pow(f,3.)*s;${HQ?"c+=(a*.8+.12)*uLit*smoothstep(.62,.76,f)*smoothstep(-.1,.4,n.y)*s*.30;":""}o=vec4(haze(c,vW),1.);`;export const mProp=HQ?mat(PROP.replace(\'o=vec4(\',`if(uCave+uSea<.5&&vW.x<300.){float e=vW.y-under(vW.xz)+.10*(w-.5);c*=mix(.70,1.,smoothstep(-.05,.60,e));c=mix(foot(vW.xz,cloudS(vW.xz)*s)*.86,c,smoothstep(.01,.17,e+.10*(nz(vW.xz*5.+vW.y*4.).b-.5)));}o=vec4(`),{head:FOOT}):mat(PROP);\n// painted peaks')],
 # people: softer step from light to shade
 ("float s=shd(vW+n*.06,1.6);float nl=dot(n,uSun),l=smoothstep(.0,.16,nl)*s;vec3 v=normalize(uEye-vW);","${HQ?CEL.replace('FACES','shd(vW+n*.06,1.6)')+'/*':''}float s=shd(vW+n*.06,1.6);float nl=dot(n,uSun),l=smoothstep(.0,.16,nl)*s;vec3 v=normalize(uEye-vW);"),
 [("c*=1.+max(uRim-1.5,0.)*1.4;`;","c*=1.+max(uRim-1.5,0.)*1.4;${HQ?'*/':''}`;"),
  ("*rim*.42;`;\nexport const mCast","*rim*.42;${HQ?'*/':''}`;\nexport const mCast")],
 ('.replaceAll(\'vO.\',\'vUv.xyx.\');return m};','.replaceAll(\'vO.\',\'vUv.xyx.\');if(HQ)m.fragmentShader=m.fragmentShader.replace(\'vec3(84.,50.,84.)*(1.+1.1*nr)\',\'vec3(290.,120.,290.)\').replace(\'(.62-.50*uK)*fu*(.7+.6*h.x)\',\'(.98-.72*uK)*(.8+.4*h.x)\').replace(\'c*=mix(.84,1.08,uK)*(.86+.28*cl);\',\'c*=mix(.88,1.06,uK);\');return m};'),
 ('const SKIN=`vec3 a=texture',HAIR_+'const SKIN=`vec3 a=texture'),
 ('vec3 a=texture(uGrass,p/11.).rgb;float n=','vec3 a=texture(uGrass,p/11.${HQ?",3.5":""}).rgb;float n='),
 # leaves: the ink lines inside them give way to the leaf's own colour
 ('vec3 a=mix(vec3(dot(t.rgb,vec3(.33))),t.rgb,.92)*vC.rgb;float s=shd(vW+uSun*.5,0.)','${HQ?"{vec4 q=textureLod(uLeaf,vUv,3.4);vec3 b=q.rgb;float d=dot(b,vec3(.3,.55,.15))-dot(t.rgb,vec3(.3,.55,.15));t.rgb=mix(t.rgb,mix(b,t.rgb,.12)*1.04,smoothstep(-.02,.07,d)*smoothstep(.35,.70,q.a));}":""}vec3 a=mix(vec3(dot(t.rgb,vec3(.33))),t.rgb,.92)*vC.rgb;float s=shd(vW+uSun*.5,0.)'),
 # plain wood and bamboo: the same soft step, never a flat black
 [('o=vec4(haze(a*mix(uShade,uLit,l),vW),1.);`,{side:T.DoubleSide});','${HQ?"vec3 v=normalize(uEye-vW);l=max(l,.34*smoothstep(-.3,.7,dot(n,normalize(v+vec3(.25,.8,0.)))));vec3 c=a*mix(uShade*1.25+.05,uLit*1.08,l);c+=(a*.8+.1)*uLit*smoothstep(.60,.76,1.-max(dot(n,v),0.))*smoothstep(-.3,.3,dot(n,uSun))*.30;o=vec4(haze(c,vW),1.);":"o=vec4(haze(a*mix(uShade,uLit,l),vW),1.);"}`,{side:T.DoubleSide});'),
  ('o=vec4(haze(a*mix(mix(uShade,vec3(.80,.62,.50),gd),uLit,l)+gd*vec3(1.,.8,.4)*.5*pow(max(dot(n,normalize(gv+vec3(.2,.7,.1))),0.),14.),vW),1.);`,{side:T.DoubleSide});','${HQ?"vec3 v=normalize(uEye-vW);l=max(l,.34*smoothstep(-.3,.7,dot(n,normalize(v+vec3(.25,.8,0.)))));vec3 c=a*mix(mix(uShade*1.25+.05,vec3(.80,.62,.50),gd),uLit*1.08,l)+gd*vec3(1.,.8,.4)*.5*pow(max(dot(n,normalize(gv+vec3(.2,.7,.1))),0.),14.);c+=(a*.8+.1)*uLit*smoothstep(.60,.76,1.-max(dot(n,v),0.))*smoothstep(-.3,.3,dot(n,uSun))*.30;o=vec4(haze(c,vW),1.);":"o=vec4(haze(a*mix(mix(uShade,vec3(.80,.62,.50),gd),uLit,l)+gd*vec3(1.,.8,.4)*.5*pow(max(dot(n,normalize(gv+vec3(.2,.7,.1))),0.),14.),vW),1.);"}`,{side:T.DoubleSide});')],
 # lens
 ('uClean:{value:0},uFocus:','ao:{value:null},uClean:{value:0},uFocus:'),
 ('uniform sampler2D a,b,r,uNz;uniform highp sampler2D z;uniform vec2 uRes;uniform vec4 uFocus;','uniform sampler2D a,b,r,uNz${HQ?",ao":""};uniform highp sampler2D z;uniform vec2 uRes;uniform vec4 uFocus;'),
 ('c/=ws;c=mix(c0,c,.55*K);','c/=ws;c=mix(c0,c,${HQ?".30":".55"}*K);${HQ?"c*=mix(vec3(1.),mix(vec3(.30,.36,.46),vec3(1.),texture(ao,u).r),K);":""}'),
 ('clamp(o1,0.,.85)*K','clamp(o1,0.,.85)*K${HQ?"*.38":""}'),
 [('t*=1.-.46*smoothstep(','t*=1.-${HQ?".20":".46"}*smoothstep('),
  ('t*=1.-(.34+.22*uCave+.14*uSea)*smoothstep(','t*=1.-${HQ?"(.15+.18*uCave+.12*uSea)":"(.34+.22*uCave+.14*uSea)"}*smoothstep(')],
 ('c*=1.+(p-.5)*.05*K;','c*=1.+(p-.5)*${HQ?".02":".05"}*K;'),
 ('export const mRays=raw(','''// soft dark where things meet: feet on ground, stone in grass, arm against body
export const mAO=raw({z:{value:null},uP:{value:new T.Vector2(1,1)},uRes:{value:new T.Vector2()}},`uniform highp sampler2D z;uniform vec2 uP,uRes;
float Z(vec2 q){float d=texture(z,q).r;return .15*420./(420.-d*419.85);}vec3 V(vec2 q){float d=Z(q);return vec3((q*2.-1.)*uP*d,-d);}
void main(){vec3 p=V(u);if(-p.z>45.){o=vec4(1.);return;}vec2 e=1./uRes;vec3 r=V(u+vec2(e.x,0.))-p,l=p-V(u-vec2(e.x,0.)),t=V(u+vec2(0.,e.y))-p,b=p-V(u-vec2(0.,e.y));vec3 n=normalize(cross(abs(r.z)<abs(l.z)?r:l,abs(t.z)<abs(b.z)?t:b));
float j=fract(52.98*fract(dot(gl_FragCoord.xy,vec2(.0671,.00584))))*6.283,R=.42,k=0.;float px=min(R/(uP.y*2.*-p.z),.16);for(int i=0;i<14;i++){float f=(float(i)+.5)/14.,a=j+float(i)*2.4;vec3 v=V(u+vec2(cos(a)*uP.y/uP.x,sin(a))*px*f)-p;float d2=dot(v,v);k+=max(dot(v,n)-.010+p.z*.0009,0.)/(d2+.012)*max(1.-d2/(R*R),0.);}
k=1.-clamp(k/14.*.34,0.,.85);o=vec4(vec3(mix(k,1.,smoothstep(26.,45.,-p.z))),1.);}`);
export const mRays=raw('''),
rim, painted,
])
# ---------- world
TESS='''
// a rounder copy of a model: every triangle is cut into n*n and bent along its smooth normals, then given a little unevenness
function round_(g,n,amp){const p=g.attributes.position,N=g.attributes.normal,u=g.attributes.uv,ix=g.index.array,key=i=>Math.round(p.getX(i)*2e3)+'_'+Math.round(p.getY(i)*2e3)+'_'+Math.round(p.getZ(i)*2e3),S={},K=[];for(let i=0;i<p.count;i++){const k=K[i]=key(i),s=S[k]??=[0,0,0];s[0]+=N.getX(i);s[1]+=N.getY(i);s[2]+=N.getZ(i)}for(const k in S){const s=S[k],l=Math.hypot(...s)||1;s[0]/=l;s[1]/=l;s[2]/=l}
  const P_=[],N_=[],U_=[],X=[],memo={},v3=i=>[p.getX(i),p.getY(i),p.getZ(i)],dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2],proj=(q,c,m)=>{const d=dot([q[0]-c[0],q[1]-c[1],q[2]-c[2]],m);return[q[0]-d*m[0],q[1]-d*m[1],q[2]-d*m[2]]};
  for(let t=0;t<ix.length;t+=3){const I=[ix[t],ix[t+1],ix[t+2]],c=I.map(v3),m=I.map(i=>S[K[i]]),id=[];for(let a=0;a<=n;a++)for(let b=0;b<=n-a;b++){const w=[1-(a+b)/n,a/n,b/n],on=[0,1,2].filter(q=>w[q]>1e-6),kk=on.map(q=>I[q]+':'+Math.round(w[q]*n)).sort().join('|');let e=on.length<3?memo[kk]:undefined;if(e===undefined){const q=[0,1,2].map(d=>c[0][d]*w[0]+c[1][d]*w[1]+c[2][d]*w[2]),r=[0,0,0];for(let j=0;j<3;j++){const z=proj(q,c[j],m[j]);for(let d=0;d<3;d++)r[d]+=z[d]*w[j]}const nn=[0,1,2].map(d=>[N.getX,N.getY,N.getZ][d].call(N,I[0])*w[0]+[N.getX,N.getY,N.getZ][d].call(N,I[1])*w[1]+[N.getX,N.getY,N.getZ][d].call(N,I[2])*w[2]),mm=[0,1,2].map(d=>m[0][d]*w[0]+m[1][d]*w[1]+m[2][d]*w[2]);
        let o=[0,1,2].map(d=>q[d]+(r[d]-q[d])*.72);const f=amp*(Math.sin(o[0]*17+o[1]*9)*Math.sin(o[1]*15-o[2]*11)+.6*Math.sin(o[2]*31+o[0]*23)*Math.sin(o[1]*29+1.7));o=o.map((x,d)=>x+mm[d]*f);e=P_.length/3;P_.push(...o);N_.push(...nn);U_.push(u.getX(I[0])*w[0]+u.getX(I[1])*w[1]+u.getX(I[2])*w[2],u.getY(I[0])*w[0]+u.getY(I[1])*w[1]+u.getY(I[2])*w[2]);if(on.length<3)memo[kk]=e}id.push(e)}
    const at=(a,b)=>id[a*(n+1)-a*(a-1)/2+b];for(let a=0;a<n;a++)for(let b=0;b<n-a;b++){X.push(at(a,b),at(a+1,b),at(a,b+1));if(b<n-a-1)X.push(at(a+1,b),at(a+1,b+1),at(a,b+1))}}
  const o=new T.BufferGeometry();o.setAttribute('position',new T.Float32BufferAttribute(P_,3));o.setAttribute('normal',new T.Float32BufferAttribute(N_,3));o.setAttribute('uv',new T.Float32BufferAttribute(U_,2));o.setAttribute('col',new T.BufferAttribute(new Uint8Array(P_.length/3*4).fill(255),4,true));o.setIndex(X);o.computeBoundingSphere();return o}
export const swaps=[];'''
change('world',[
 ('export const swaps=[];',''),
 ('export const kit={},kitLo={};',TESS+'export const kit={},kitLo={};'),
 ('kit[k]=g;kitLo[k]=lo}}',"kit[k]=g;kitLo[k]=lo;if(P.HQ&&(k=='rocks'||k=='pillar'||k=='trunk')){kit[k]=round_(g,matchMedia('(pointer:coarse)').matches?2:k=='rocks'?4:2,k=='rocks'?.006:.0025);kit[k].mid=g}}}"),
 ('tube=(pts,r0,r1,seg=7)=>{seg=thin?4:Math.round(seg*1.45);','tube=(pts,r0,r1,seg=7)=>{seg=P.HQ?(thin?7:Math.round(seg*2.2)):thin?4:Math.round(seg*1.45);'),
 ('n=thin?(pts.length-1)*2:Math.max(5,pts.length*3)','n=thin?(pts.length-1)*(P.HQ?4:2):Math.max(5,pts.length*3)*(P.HQ?2:1)'),
 ('function blades(L){const p=','function blades(L){if(P.HQ){const p=[],c=[],nn=[],u=[],ix=[],B=5;for(let b=0;b<B;b++){const o=p.length/3,a=b*2.4+.6,r=.05+.055*Math.sqrt(b),x=Math.cos(a)*r,z=Math.sin(a)*r,H=[.29,.20,.25,.16,.22][b],ang=b*2.1+.4,cs=Math.cos(ang),sn=Math.sin(ang),lx=-sn*(.05+.028*b),lz=cs*(.05+.028*b);for(const[h,k]of L)for(const s of k?[-1,1]:[0]){p.push(x+h*h*lx,H*h*(1-.10*h*h),z+h*h*lz);c.push(h,b/B,0,1);nn.push(cs*s*k,0,sn*s*k);u.push(s,h)}const n=L.length-1;for(let i=0;i<n;i++){const a=o+i*2;i<n-1?ix.push(a,a+1,a+3,a,a+3,a+2):ix.push(a,a+1,a+2)}}const g=new T.InstancedBufferGeometry(),f=(k,a,m)=>g.setAttribute(k,new T.Float32BufferAttribute(a,m));f("position",p,3);f("col",c,4);f("normal",nn,3);f("uv",u,2);g.setIndex(ix);return g}const p='),
 ('for(const L of[[[0,.9],[.3,1],[.58,.80],[.82,.46],[1,0]],[[0,1],[.6,.72],[1,0]]]){','for(const L of P.HQ?[matchMedia("(pointer:coarse)").matches?[[0,.25],[.35,1],[.72,.68],[1,0]]:[[0,.22],[.2,.80],[.42,1],[.64,.80],[.84,.45],[1,0]],[[0,.75],[.5,.95],[1,0]]]:[[[0,.9],[.3,1],[.58,.80],[.82,.46],[1,0]],[[0,1],[.6,.72],[1,0]]]){'),
])
# ---------- people / monkey
FURK="{fur:(r,g,b,y)=>{const s=(a,b,x)=>{x=Math.min(1,Math.max(0,(x-a)/(b-a)));return x*x*(3-2*x)};return s(.08,.18,g-b)*s(.0,.05,r-g)*s(.12,.26,r)},shape:q=='head'?7:4,soft:3,mass:q=='head'?36:14,paint:q=='head'?40:24}"
TAIL="P.mat(`float tp=smoothstep(.50,.98,vUv.y);vec3 a=mix(vec3(.74,.45,.17),vec3(.90,.65,.29),tp);a*=mix(.90,1.05,smoothstep(.2,.8,nz(vec2(vUv.x*3.,vUv.y*1.2)).g));`+P.CEL.replace('FACES','shd(vW+n*.06,1.6)')+`o=vec4(haze(c,vW),1.);`,{defines:{HERO:1}})"
change('monkey',[
 [("for(const q of['body','head','face']){const c=add(k.parts[q].g,wetly(q=='body'?skin(m[q],q,kd):wn(skin(m[q],q,kd)),Wt),main);","for(const q of['body','head','face']){const hq=P.HQ&&kd==null&&q!='face',cl=x=>hq?P.clean(x,q):x;if(hq)P.tidy(k.parts[q],m[q],"+FURK+");const c=add(k.parts[q].g,wetly(q=='body'?cl(skin(m[q],q,kd)):wn(cl(skin(m[q],q,kd))),Wt),main);"),  # chapter 1
  ("for(const q of['body','head','face']){const c=add(k.parts[q].g,wetly(q=='body'?skin(m[q],q):worn(skin(m[q],q)),Wt),main);","for(const q of['body','head','face']){const hq=P.HQ&&q!='face',cl=x=>hq?P.clean(x,q):x;if(hq)P.tidy(k.parts[q],m[q],"+FURK+");const c=add(k.parts[q].g,wetly(q=='body'?cl(skin(m[q],q)):worn(cl(skin(m[q],q))),Wt),main);"),  # chapter 3
  ("for(const q of['body','head','face']){const c=add(k.parts[q].g,skin(m[q],q,k.kid),main);","for(const q of['body','head','face']){const hq=P.HQ&&k.kid==null&&q!='face',cl=x=>hq?P.clean(x,q):x;if(hq)P.tidy(k.parts[q],m[q],"+FURK+");const c=add(k.parts[q].g,cl(skin(m[q],q,k.kid)),main);"),  # chapter 2
  ("for(const q of['body','head','face']){const c=add(k.parts[q].g,skin(m[q],q),main);","for(const q of['body','head','face']){const hq=P.HQ&&q!='face',cl=x=>hq?P.clean(x,q):x;if(hq)P.tidy(k.parts[q],m[q],"+FURK+");const c=add(k.parts[q].g,cl(skin(m[q],q)),main);")],  # chapters 4 to 8
 [(p,"if(!P.HQ)"+p) for p in ("a.lay.push([add(k.parts[q].g,q=='body'||kd!=null?mLine:mLineHead,edge),k.parts[q]])}","a.lay.push([add(k.parts[q].g,q=='body'?mLine:mLineHead,edge),k.parts[q]])}","a.lay.push([add(k.parts[q].g,mLine,edge),k.parts[q]])}")],
 [("export const mTail=kid=>kidly(P.mat(`","export const mTail=kid=>P.HQ&&kid==null?"+TAIL+":kidly(P.mat(`"),
  ("export const mTail=()=>P.mat(`","export const mTail=()=>P.HQ?"+TAIL+":P.mat(`")],
 ("export const mTailLine=()=>mLine;","export const mTailLine=()=>{if(!P.HQ)return mLine;const m=mLine.clone();m.visible=false;return m};"),
])
change('people',[('P.mTailFur(tint,i/s,.032,hero)','P.mTailFur(tint,i/s,P.HQ?.012:.032,hero)'),
 ("this.pit+=this.vp*d;","this.pit+=this.vp*d;if(P.HQ&&Math.abs(this.pit)>.34){this.pit=Math.sign(this.pit)*.34;this.vp*=.5}"),
 # one move melts into the next: keep the difference in pose and in speed at the switch and let it die away
 ("play(c,{fade=.18,v=1,loop=1,t=0}={}){this.v=v;if(this.clip==c)return this;","play(c,{fade=.18,v=1,loop=1,t=0}={}){this.v=v;if(this.clip==c)return this;if(P.HQ){this.melt=1;this.hl=Math.max(.045,fade*.36)}"),
 ("if(w<1){Q.copy(this.from[b]).slerp(B,w);B.copy(Q)}}","if(P.HQ)this.inert(b,B,dt,q,n,L,t);else if(w<1){Q.copy(this.from[b]).slerp(B,w);B.copy(Q)}}this.melt=0;"),
 ("pose(dt){const k=this.k,","pose(dt){const go=P.HQ&&this.k.parts&&dt>0?this.pace(dt):0;this.pose_(dt);if(go||this.legs?.g>0)this.stride(dt)}\n  pose_(dt){const k=this.k,"),
 ("  // stand up straight, as in the painting, by a share w",r"""  inert(b,B,dt,q,n,L,t){const S=this.off??=this.bones.map(()=>({x:V3(),v:V3(),a:new T.Quaternion(),b:new T.Quaternion(),k:0})),s=S[b];if(this.melt&&s.k>1){rotv(s.x,s.a,B);if(dt>0){rotv(IV,s.a,s.b).divideScalar(Math.max(this.dt_||dt,.008));let t2=t+.03*Math.sign(this.v||1);t2=this.loop?((t2%L)+L)%L:Math.min(Math.max(t2,0),L);const f=t2/L*(n-1),i=Math.min(f|0,n-2);curve(IQ,q,b*n,i,n,f-i,this.loop);rotv(IW,IQ,B).multiplyScalar(Math.abs(this.v)/.03);s.v.copy(IV).sub(IW).clampLength(0,9)}}
    if(s.x.lengthSq()>1e-8||s.v.lengthSq()>1e-6){const y=1.678/(this.hl||.06),e=Math.exp(-y*dt);IV.copy(s.v).addScaledVector(s.x,y);s.x.addScaledVector(IV,dt).multiplyScalar(e);s.v.addScaledVector(IV,-y*dt).multiplyScalar(e);const l=s.x.length();if(l>1e-5)B.premultiply(IQ.setFromAxisAngle(IW.copy(s.x).divideScalar(l),l))}
    if(dt>0||!s.k){s.b.copy(s.a);s.a.copy(B);s.k++;if(!b)this.dt_=dt}}
  // steps that cover the ground: how fast the body really moves sets the rhythm first, then the length of the step; a foot on the ground stays where it landed
  pace(dt){const G=this.legs??={p:this.g.position.clone(),s:0,g:0,k:1,f:[0,1].map(()=>({o:V3(),l:V3(),a:V3(),d:0,r:0,u:0}))},c=this.clip,on=c=='run'||c=='walk',d=Math.hypot(this.g.position.x-G.p.x,this.g.position.z-G.p.z)/dt;G.p.copy(this.g.position);if(d<14)G.s+=(d-G.s)*Math.min(1,dt*14);const go=on&&G.s>.3;G.g+=clamp((go?1:0)-G.g,-dt*7,dt*7);if(go){const N=(c=='walk'?.45:this.k.H.bones.length&&this.k.fur?2.9:2.6)*this.g.scale.x,R=G.s/N;this.v=clamp(Math.pow(R,.62),.45,2.2);G.k=clamp(R/this.v,.6,1.6)}return go}
  stride(dt){const G=this.legs;this.g.updateMatrixWorld(true);const h=this.g.rotation.y,sx=Math.sin(h),sz=Math.cos(h),sc=this.g.scale.x,gy=this.g.position.y,run=this.clip=='run';['Left','Right'].forEach((s,i)=>{const U=this.b[s+'UpLeg'],K=this.b[s+'Leg'],F=this.b[s+'Foot'],B=this.b[s+'ToeBase'];if(!U||!K||!F||!B)return;const f=G.f[i],a=this.at(s+'UpLeg',V3()),b=this.at(s+'Leg',V3()),c=this.at(s+'Foot',V3()),t=this.at(s+'ToeBase',V3());
      const z=(c.x-a.x)*sx+(c.z-a.z)*sz,e=z*(G.k-1);c.x+=sx*e;c.z+=sz*e;t.x+=sx*e;t.z+=sz*e;const low=(t.y-gy)/sc;if(low>.075)f.r=0;let dn=!f.r&&low<(f.d?.075:.045)&&G.s>.3&&(run||this.clip=='walk');if(dn){if(!f.d)f.l.set(t.x+f.o.x,0,t.z+f.o.z);const back=(f.l.x-a.x)*sx+(f.l.z-a.z)*sz;f.o.set(f.l.x-t.x,0,f.l.z-t.z);if(back<-.25*sc||f.o.length()>.40*sc){dn=false;f.r=1}else f.u=Math.max(0,f.u-dt*2)}if(!dn){f.o.multiplyScalar(Math.exp(-dt*(f.r?8:20)));f.u=f.r?Math.min(.07,f.u+dt*2.6):Math.max(0,f.u-dt*.5)}f.d=dn;IV.copy(f.o);IV.y=f.u*sc;f.a.lerp(IV,1-Math.exp(-dt*SOFT));
      c.add(f.a);const w=G.g,c0=this.at(s+'Foot',V3());c.lerpVectors(c0,c,w);const l1=a.distanceTo(b),l2=b.distanceTo(c0),v=c.clone().sub(a),D0=v.length(),LM=(l1+l2)*.985,LS=(l1+l2)*.90,D=Math.max(Math.abs(l1-l2)*1.05,D0<LS?D0:LS+(LM-LS)*(1-Math.exp(-(D0-LS)/(LM-LS))));v.normalize();const x=(l1*l1-l2*l2+D*D)/(2*D),y=Math.sqrt(Math.max(0,l1*l1-x*x)),n=b.clone().sub(a);n.addScaledVector(v,-n.dot(v));if(n.lengthSq()<1e-7)n.set(sx,0,sz).addScaledVector(v,-(sx*v.x+sz*v.z));n.normalize();const kn=a.clone().addScaledVector(v,x).addScaledVector(n,y),en=a.clone().addScaledVector(v,D),fq=F.getWorldQuaternion(new T.Quaternion());
      this.aim(s+'UpLeg',s+'Leg',kn);this.aim(s+'Leg',s+'Foot',en);F.quaternion.copy(K.getWorldQuaternion(new T.Quaternion()).invert().multiply(fq));F.updateMatrixWorld(true)})}
  // stand up straight, as in the painting, by a share w"""),
 ("const Q=new T.Quaternion(),Q2=V3();","const SOFT=50,Q=new T.Quaternion(),Q2=V3(),IV=V3(),IW=V3(),IQ=new T.Quaternion(),IR=new T.Quaternion(),rotv=(o,a,b)=>{IR.copy(b).invert().premultiply(a);if(IR.w<0)IR.set(-IR.x,-IR.y,-IR.z,-IR.w);const s=Math.hypot(IR.x,IR.y,IR.z);return o.set(IR.x,IR.y,IR.z).multiplyScalar(s<1e-6?2:2*Math.atan2(s,IR.w)/s)};"),
])
change('person',[("for(const q of['body','head','face']){const c=add(k.parts[q].g,skin(m[q],q),main);","for(const q of['body','head','face']){if(P.HQ&&q!='face')P.tidy(k.parts[q],m[q],{fur:q=='head'?(r,g,b)=>r+g+b<1.05&&b<r+.05?1:0:0,shape:q=='head'?6:3,soft:3,mass:q=='head'?26:0,paint:q=='head'?40:10,tips:.8});const c=add(k.parts[q].g,P.HQ&&q!='face'?P.clean(skin(m[q],q),q):skin(m[q],q),main);"),
 ("a.lay.push([add(k.parts[q].g,mLine,edge),k.parts[q]])}","if(!P.HQ)a.lay.push([add(k.parts[q].g,mLine,edge),k.parts[q]])}"),
])
# ---------- game
change('game',[
 ("const gl=new T.WebGLRenderer(","const gl=P.GPU.r=new T.WebGLRenderer("),
 ("GAME.store.getItem('mkq')","GAME.store.getItem(P.HQ?'mkq2':'mkq')"),("GAME.store.setItem('mkq',scale)","GAME.store.setItem(P.HQ?'mkq2':'mkq',scale)"),
 ('else if(m>19&&scale>.6){trial={m,s:scale};scale*=.84;size()}','else if(m>19&&scale>.6){trial={m,s:scale};scale*=.84;size();calmN=0}else if(P.HQ&&scale<1&&m<17.4&&++calmN>climbN){calmN=0;climbN*=2;scale=Math.min(1,scale/.84);size()}'),
 ('let last=0,fr=[],trial=null','let calmN=0,climbN=8,last=0,fr=[],trial=null'),
 ('capPx=tablet?2.7e6:coarse?1.8e6:2.6e6','capPx=P.HQ?(tablet?3.6e6:coarse?2.4e6:8.3e6):tablet?2.7e6:coarse?1.8e6:2.6e6'),
 [('w.sow(tablet?19000:coarse?13000:22000)','w.sow(P.HQ?(tablet?42000:coarse?20000:78000):tablet?19000:coarse?13000:22000)'),
  ('w.sow(tablet?24000:coarse?15000:30000)','w.sow(P.HQ?(tablet?42000:coarse?20000:78000):tablet?24000:coarse?15000:30000)')],
 ('o.geometry=d>16?f:n}','o.geometry=P.HQ&&n.mid?d>70?f:d>15?n.mid:n:d>16?f:n}'),
 ('const soft=[0,1,2].map(','const aoT=P.HQ&&[0,1].map(()=>new T.WebGLRenderTarget(4,4,{depthBuffer:false,generateMipmaps:false,minFilter:T.LinearFilter,magFilter:T.LinearFilter}));if(aoT)P.post.uniforms.ao.value=aoT[0].texture;const soft=[0,1,2].map('),
 ('for(const s of soft)s.setSize(','if(aoT)for(const s of aoT)s.setSize(Math.ceil(w*d/2),Math.ceil(h*d/2));for(const s of soft)s.setSize('),
 ('  pass(P.post,null);ink()}','  if(aoT&&PU.uClean.value<.99){const A=P.mAO.uniforms,b=P.mBlur.uniforms,t=Math.tan(cam.fov*Math.PI/360),W=main.width,H=main.height;A.z.value=main.depthTexture;A.uP.value.set(t*cam.aspect,t);A.uRes.value.set(W,H);pass(P.mAO,aoT[0]);b.a.value=aoT[0].texture;b.uD.value.set(2/W,0);pass(P.mBlur,aoT[1]);b.a.value=aoT[1].texture;b.uD.value.set(0,2/H);pass(P.mBlur,aoT[0])}\n  pass(P.post,null);ink()}'),
])
# ===== Part 2: everyone else
skip = has('people', 'const even=')
KEEP=r""" // where the painting is a pattern (armour, embroidery) rather than a wash, F keeps it
 if(o.keep){for(let i=0;i<m;i++)F[i]=Math.hypot(C[i*3]-C0[i*3],C[i*3+1]-C0[i*3+1],C[i*3+2]-C0[i*3+2]);for(let z=0;z<10;z++){const G=F.slice();for(let i=0;i<m;i++){let s=0;for(let e=st[i];e<st[i+1];e++)s+=G[L[e]];F[i]=G[i]*.4+.6*s/(st[i+1]-st[i]||1)}}for(let i=0;i<m;i++)F[i]=Math.min(1,Math.max(0,(F[i]-o.keep)/o.keep))}
"""
change('paint',[
 # clean(x,part): 8 and 9 are the one-mesh people. 9 looks at the painting a little blurred, so lone brush marks go; 8 keeps most of the painting, for faces painted on
 ("'texture(uMap,vUv).rgb;{vec3 t=a,q=vP.rgb;float d=length(t-q);a=mix(q,t,max(smoothstep(.16,.34,d)*(1.-vP.a),0.));}');x.fragmentShader=x.fragmentShader.replace(",
  "`texture(uMap,vUv).rgb;{vec3 t=a,q=vP.rgb;float d=length(${part==9?'textureLod(uMap,vUv,2.2).rgb':'t'}-q);a=mix(q,t,${part==9?'max(smoothstep(.16,.34,d),vP.a)':part==8?'smoothstep(.03,.12,d)':'max(smoothstep(.16,.34,d)*(1.-vP.a),0.)'});}`);if(!(part>7))x.fragmentShader=x.fragmentShader.replace("),
 (" for(let z=0;z<(o.paint??14);z++){"," const C0=o.keep&&C.slice();for(let z=0;z<(o.paint??14);z++){"),
 (" for(let z=0;z<(o.shape??4);z++){",KEEP+" for(let z=0;z<(o.shape??4);z++){"),
 # no ink lines round people, animals or what they carry
 ("export const mEdge=edge(0),mEdgeHero=edge(1);","export const mEdge=edge(0),mEdgeHero=edge(1);if(HQ)mEdge.visible=mEdgeHero.visible=false;"),
])
# the little monkeys too, not only their king
change('monkey',[lambda text, name: text.replace("P.HQ&&kd==null&&q!='face'","P.HQ&&q!='face'").replace("P.HQ&&k.kid==null&&q!='face'","P.HQ&&q!='face'")])
EVEN="const even=(k,m)=>{if(!k.even){k.even=1;const g=k.g,n=g.attributes.normal,q=new Float32Array(n.count*3);for(let i=0;i<n.count;i++){q[i*3]=n.getX(i);q[i*3+1]=n.getY(i);q[i*3+2]=n.getZ(i)}const N=new T.BufferAttribute(q,3);g.setAttribute('normal',N);k.lo.setAttribute('normal',N);P.tidy({g,far:k.lo,rest:g.attributes.position.array.slice(),nor0:q.slice()},k.map2||k.map,{shape:3,soft:3,paint:12,keep:.045})}return P.clean(m,k.face?.uFaces.value.image?.width>1?9:8)};\n"
change('people',[
 # one mesh each, smoothed the first time that person appears
 ("[m,hero?P.mEdgeHero:P.mEdge].map(","[P.HQ?even(k,m):m,hero?P.mEdgeHero:P.mEdge].map("),
 ("export class Actor{",EVEN+"export class Actor{"),
])
# ---------- animals
change('tiger',[(",.0035,.016);'});",",.0035,.016);'});if(P.HQ)edge.visible=false;")])
change('horses',[("+'w.xyz+=vN*clamp(distance(w.xyz,cameraPosition)*.0012,.0035,.016);'});","+'w.xyz+=vN*clamp(distance(w.xyz,cameraPosition)*.0012,.0035,.016);'});if(P.HQ)edge.visible=false;")])
change('dragon',[(",.006,.05);',defines:{HERO:1}});",",.006,.05);',defines:{HERO:1}});if(P.HQ)ink.visible=false;")])

if not ready:
    print(f'{folder}: has the clean look already')
    sys.exit()
for f, text in ready.items():
    f.write_text(text, encoding='utf8')
print(f'{folder}: clean look put in {len(ready)} files')
