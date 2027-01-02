// The older Monkey King: one painted body, a tail, hair that swings, eyes that look about. He takes the place of the
// close-up young Monkey (monkey.js) and answers to the same calls: kit, dress, finish, wrap.
import*as T from'three';import*as P from'./paint.js';import{casters,B,mesh}from'./world.js';import{clamp}from'./land.js';import{hand}from'./moves.js';import*as RM from'./monkey.js';import{VRMSpringBoneManager as Springs,VRMSpringBoneJoint as Joint}from'./springbone.js';
const V=(x=0,y=0,z=0)=>new T.Vector3(x,y,z),{exp,PI}=Math,lerp=(a,b,t)=>a+(b-a)*t,ease=t=>t*t*(3-2*t),rnd=Math.random;
// where things are on each body, in metres: face = height of the painted square, its side, how far forward it starts, its middle;
// hole = where a staff runs through each closed hand (right, left), from the hand's own joint; eyes = the two irises in the
// square (x, y from its top left), their half width; hair = the height it starts at, the middle of the skull
export const WHO={
  young:{lips:[.5,.63,.235,.15],arm:1.45,face:[.9531,.20294,.02,-.00446],hole:[[-.030,.100,.005],[-.008,.080,.012]],eyes:[.3587,.3353,.6404,.3350,.0397],hair:[.985,-.035,.075]},
  warrior:{lips:[.5,.60,.235,.155],arm:1.7,face:[1.12954,.23647,.02,0],hole:[[-.020,.103,.0],[.015,.105,.0]],eyes:[.3678,.3005,.6400,.3005,.03125],hair:[1.165,-.042,.088]}};
const TUFT=[[0,1,.25],[.5,.9,.2],[-.5,.9,.2],[0,.9,-.5],[.95,.35,.05],[-.95,.35,.05],[.6,.5,-.6],[-.6,.5,-.6],[0,.2,-1],[.6,-.35,-.75],[-.6,-.35,-.75]].map(a=>V(...a).normalize());
export async function kit(who,H,b64,map,tex){const raw=Uint8Array.from(atob(b64),c=>c.charCodeAt(0)),buf=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('deflate'))).arrayBuffer(),W=WHO[who],R=(k,Y)=>new Y(buf,H[k][0],H[k][1]);
  const pos=R('pos',Float32Array),n8=R('nor',Int8Array),nor=new Float32Array(n8.length),jt=R('jt',Uint8Array).slice(),wt=R('wt',Uint8Array).slice();for(let i=0;i<nor.length;i++)nor[i]=n8[i]/127;
  const inv=Array.from({length:H.bones.length},(_,i)=>new T.Matrix4().fromArray(R('inv',Float32Array),i*16)),bones=H.bones.slice(),hi=bones.findIndex(b=>b[0]=='Head'),top=V().setFromMatrixPosition(inv[hi].clone().invert());
  // hair: a joint for each tuft, standing on the skull; points above it follow the nearest ones, the more the further out they are
  const[hy,hz,hr]=W.hair,mid=V(W.face[3],hy,hz),tips=[];TUFT.forEach((d,k)=>{const at=mid.clone().addScaledVector(d,hr*.8),m=at.clone().applyMatrix4(inv[hi]),e=mid.clone().addScaledVector(d,hr*1.75).applyMatrix4(inv[hi]).sub(m);bones.push(['mane'+k,hi,m.toArray(),[0,0,0,1]]);inv.push(new T.Matrix4().makeTranslation(-m.x,-m.y,-m.z).multiply(inv[hi]));tips.push(e)});
  const p=V(),d=V(),hn=24+TUFT.length;for(let i=0;i<jt.length/4;i++){let h=0;for(let k=0;k<4;k++)if(jt[i*4+k]==hi)h+=wt[i*4+k];if(h<250)continue;p.fromArray(pos,i*3);d.copy(p).sub(mid);const r=d.length();d.divideScalar(r||1);const face=clamp((p.z-mid.z-.035)/.03,0,1)*clamp((mid.y+.055-p.y)/.02,0,1),w=ease(clamp((r-hr*1.02)/(hr*.75),0,1))*(1-face)*.9;if(w<.02)continue;const s=TUFT.map((t,k)=>[exp((t.dot(d)-1)*9),k]).sort((a,b)=>b[0]-a[0]).slice(0,3),S=s.reduce((a,b)=>a+b[0],0);let left=255;s.forEach(([v,k],q)=>{const b=Math.round(w*v/S*255);jt[i*4+q+1]=24+k;wt[i*4+q+1]=b;left-=b});jt[i*4]=hi;wt[i*4]=left}
  const g=new T.BufferGeometry(),lo=new T.BufferGeometry(),n=pos.length/3,A={position:new T.BufferAttribute(pos,3),normal:new T.BufferAttribute(nor,3),uv:new T.BufferAttribute(R('uv',Float32Array),2),skinIndex:new T.BufferAttribute(jt,4),skinWeight:new T.BufferAttribute(wt,4,true),col:new T.BufferAttribute(new Uint8Array(n*4).fill(255),4,true)};for(const k in A){g.setAttribute(k,A[k]);lo.setAttribute(k,A[k])}g.setIndex(new T.BufferAttribute(R('ix',Uint16Array),1));lo.setIndex(new T.BufferAttribute(R('lod',Uint16Array),1));
  P.tidy({g,far:lo,rest:pos.slice(),nor0:nor.slice()},map,{shape:3,soft:3,paint:12,keep:.045});
  const q={},h={};for(const c in H.clips){q[c]=new Int16Array(buf,...H['q_'+c]);h[c]=new Float32Array(buf,...H['h_'+c])}let t=0,ht=h.jump;for(let i=0;i<ht.length/3;i++)if(ht[i*3+1]>ht[t*3+1])t=i;
  return{H:{...H,bones},who,hi,W,parts:{},g,lo,map,tex,tips,inv,q,h,rest:H.bones[0][2],peak:t/20,fur:1,nb:24}}
// a hat holds down the hair under it, a wreath the hair it goes round (only what belongs to the head: an arm may pass by)
export const uWorn=RM.uWorn||{uHat:{value:new T.Matrix4()},uHold:{value:new T.Vector2()}};
const press=(m,hi)=>{m.uniforms.uHat=uWorn.uHat;m.uniforms.uHold=uWorn.uHold;m.vertexShader=m.vertexShader.replace('void main(){','uniform mat4 uHat;uniform vec2 uHold;void main(){').replace('vW=w.xyz;vN=',`if(uHold.x+uHold.y>0.){vec4 h=(step(${hi-.5},skinIndex)-step(${hi+.5},skinIndex)+step(23.5,skinIndex))*skinWeight;if(h.x+h.y+h.z+h.w>.5){vec4 q=uHat*w;float f=smoothstep(-.42,.22,q.y)*uHold.x;vec3 e=q.xyz/vec3(.97,1.12,.97);float l=length(e),t=l<.55?l:.55+.36*(1.-exp((.55-l)/.36));q.xyz=mix(q.xyz,q.xyz*t/max(l,1e-3),f);
float r=length(q.xz),g=exp(-q.y*q.y/.10)*uHold.y;q.xz*=mix(1.,min(1.,1./max(r,1e-3)),g);w=inverse(uHat)*q;}}vW=w.xyz;vN=`)};
// the face: eleven painted cells (4 by 3) laid on the front of the head. Talking changes only the mouth; the irises are drawn
// apart, into the whites of the painted eyes, so that he can look about
const FACE=m=>{const E=m.W.eyes,Z=m.W.lips;return`
#ifdef FUR
uniform sampler2D uFaces,uFaceA,uIris,uWhite;uniform vec3 uFace,uFaceC,uLips;uniform vec2 uGaze;uniform float uFaceX,uTell;
vec2 cellAt(vec2 s,float i){return vec2((mod(i,4.)+clamp(s.x,.004,.996))/4.,1.-(floor(i/4.)+clamp(1.-s.y,.004,.996))/3.);}
vec3 fcell(vec2 s,float i){return textureGrad(uFaces,cellAt(s,i),dFdx(s)*vec2(.25,.3333),dFdy(s)*vec2(.25,.3333)).rgb;}
vec2 fsq(vec3 p){return(p.xy-vec2(uFaceX,uFaceC.x))/uFaceC.y+.5;}
float fmask(vec3 p){vec2 s=fsq(p);return p.z<uFaceC.z||s.x<0.||s.x>1.||s.y<0.||s.y>1.?0.:texture(uFaceA,s).r;}
vec3 fcol(vec3 p){vec2 s=fsq(p);float z=smoothstep(0.,1.,uFace.z);vec3 a=mix(fcell(s,uFace.x),fcell(s,uFace.y),z);vec2 q=vec2(s.x,1.-s.y);
 if(uTell>.003){float k=1.-smoothstep(.78,1.,length((q-vec2(${Z[0]},${Z[1]}))/vec2(${Z[2]},${Z[3]})));a=mix(a,mix(fcell(s,uLips.x),fcell(s,uLips.y),uLips.z),k*uTell);}
 float w=mix(textureLod(uWhite,cellAt(s,uFace.x),0.).r,textureLod(uWhite,cellAt(s,uFace.y),0.).r,z);
 if(w>.02){vec2 e=q.x<.5?vec2(${E[0]},${E[1]}):vec2(${E[2]},${E[3]}),g=(q-e-uGaze)/${E[4]};if(max(abs(g.x),abs(g.y))<1.){vec4 i=texture(uIris,vec2(g.x,-g.y)*.5+.5);a=mix(a,i.rgb,i.a*smoothstep(.1,.8,w));}}
 return a;}
#endif
`};
// the game's feelings, as cells: calm, shut, glad, laughing, surprised, angry, looking left, looking right, sad
const CELL=[0,1,6,5,8,3,0,0,7];
export function dress(a){const k=a.k,main=new T.Group(),sk=new T.Skeleton(a.bones,k.inv);const edge=new T.Group();a.g.add(main,edge);a.mesh=[main,edge];a.sk=sk;a.gaze={value:new T.Vector2()};a.wetU={value:0};a.wet=a.wetN=0;
  const{uFaces,uFaceA,uFaceC}=k.face,x=P.clean(P.mCast(k.map,null,1,{uFaces,uFaceA,uFaceC,uFace:a.face,uTell:a.tell={value:0},uLips:a.lips={value:V()},uFaceX:{value:k.W.face[3]},uIris:{value:k.tex.iris},uWhite:{value:k.tex.white},uGaze:a.gaze}),9);x.fragmentShader=x.fragmentShader.replace(P.FACE,()=>FACE(k));
  RM.wetly?.(x,a.wetU);press(x,k.hi);const o=a.skin=new T.SkinnedMesh(k.g,x);o.bind(sk,new T.Matrix4());o.frustumCulled=false;o.userData.d=P.mDepth;o.userData.hi=k.g;o.userData.lo=k.lo;casters.push(o);main.add(o);
  const q=new T.Quaternion();k.inv[k.H.bones.findIndex(b=>b[0]=='Head')].decompose(V(),q,V());a.hq=q;a.near=1;a.mood=0;a.blink=1.5;a.bt=-1;a.dart=[0,0,0];a.gz=[0,0];a.fing=[];
  a.spr=new Springs();a.hair=TUFT.map((_,i)=>{const b=a.b['mane'+i],t=new T.Object3D();t.position.copy(k.tips[i]);b.add(t);a.spr.addJoint(new Joint(b,t,{stiffness:3.4,dragForce:.35,gravityPower:0,gravityDir:V(0,-1,0),hitRadius:.004}));return b});a.fresh=2;return a}
// the tail: as thick as a wrist at the root, slimmer towards a soft full end
export const girth=(u,a)=>{const q=clamp((1-u)/.09,0,1);return(.027-.009*Math.min(1,u*1.5)+.007*ease(clamp((u-.6)/.3,0,1)))*Math.sqrt(1-(1-q)*(1-q))*(1+.05*Math.sin(a*3+u*26))+.0004};
const fur=(x,w)=>{const[c,d]=w=='young'?['.60,.41,.19','.72,.53,.27']:['.66,.47,.22','.78,.60,.31'],f=x.userData.f0||(x.userData.f0=x.fragmentShader);x.fragmentShader=f.replace('vec3(.74,.45,.17)',`vec3(${c})`).replace('vec3(.90,.65,.29)',`vec3(${d})`);x.needsUpdate=true};
// he grows up: the same bones and the same moves, in the other body
export function become(a,k){for(const o of a.mesh)a.g.remove(o);casters.splice(casters.indexOf(a.skin),1);a.skin.material.dispose();for(const b of a.hair)b.clear();a.k=k;k.fur=0;k.H.bones.forEach(([,,p,r],i)=>{a.bones[i].position.fromArray(p);if(i>=24)a.bones[i].quaternion.fromArray(r)});a.fy=a.y=k.rest[1];a.init=0;a.cell=undefined;a.last=null;a.off=undefined;dress(a);if(a.tail){a.tail.own=0;a.tail.first=1}a.pose(0);a.g.updateMatrixWorld(true);return a}
const v0=V(),v1=V(),q0=new T.Quaternion(),q1=new T.Quaternion(),q2=new T.Quaternion(),LOOK={6:-1,7:1};
export function finish(a,dt,cam){if(!a.g.visible)return;const d=Math.min(dt,.05),k=a.k;k.fur=0;if(a.tail&&!a.tail.own){a.tail.own=1;fur(a.tail.m[0].material,k.who)}a.g.updateMatrixWorld(true);
  if(cam){const s=a.at('Head').distanceTo(v0.setFromMatrixPosition(cam.matrixWorld))*Math.tan(cam.fov*PI/360)/a.g.scale.y,n=a.near?s<3.4:s<3;if(n!=a.near){a.near=n;a.skin.geometry=n?k.g:k.lo}}
  // the painted feeling, and a blink now and then
  const m=CELL[a.mood]??0,f=a.face.value;a.blink-=d;if(a.blink<0&&a.bt<0){a.bt=.12;a.blink=rnd()<.18?.3:1.6+rnd()*3.4}if(a.bt>=0)a.bt-=d;const want=a.bt>0&&m!=5?1:m;if(a.cell!==want){a.cell=want;f.set(f.z>.5?f.y:f.x,want,0)}f.z=Math.min(1,f.z+d*(a.bt>0?24:12));
  // talking: the louder, the wider; between "ee", "oo" and a plain open mouth the lips wander
  {const t=a.talk.value,l=a.lips.value;a.tell.value=t.x;if(t.x>.003){const T0=P.U.uT.value,y=t.y,c=y<.16?0:Math.sin(T0*9.1)*.6+Math.sin(T0*5.3+1)*.5,n=y<.16?0:c<-.45?10:c>.5?9:y>.72?6:6;if(l.y!=n&&l.z>.85){l.x=l.y;l.y=n;l.z=0}l.z=Math.min(1,l.z+d*16)}}
  // the eyes go to the place he is minding; the head follows later
  a.dart[2]-=d;if(a.dart[2]<0){a.dart[2]=.5+rnd()*1.9;a.dart[0]=(rnd()-.5)*.24;a.dart[1]=(rnd()-.5)*.14}let gx=LOOK[a.mood]||0,gy=0;if(a.eyeTo&&!gx){a.b.Head.getWorldQuaternion(q0).multiply(a.hq).invert();v0.copy(a.eyeTo).sub(a.at('Head')).normalize().applyQuaternion(q0);if(v0.z>.15){gx=clamp(v0.x/v0.z*1.5,-1,1);gy=clamp((v0.y/v0.z-.06)*1.3,-.8,.8)}}a.gz[0]+=(gx+a.dart[0]-a.gz[0])*(1-exp(-d*22));a.gz[1]+=(gy+a.dart[1]-a.gz[1])*(1-exp(-d*22));a.gaze.value.set(a.gz[0]*k.W.eyes[4]*.62,-a.gz[1]*k.W.eyes[4]*.4);
  a.wet=Math.max(0,a.wet-dt/24);a.wetN+=(a.wet-a.wetN)*(1-exp(-d*(a.wet>a.wetN?14:2)));a.wetU.value=ease(clamp(a.wetN*1.6,0,1))*.4;
  const hp=a.at('Hips',v1);if(a.fresh||a.last&&a.last.distanceTo(hp)>1.6){if(a.fresh>0)a.fresh--;for(const b of a.hair)b.quaternion.identity();a.g.updateMatrixWorld(true);if(!a.init){a.spr.setInitState();a.init=1}a.spr.reset()}(a.last||(a.last=V())).copy(hp);for(let r=d;r>1e-5;r-=1/60)a.spr.update(Math.min(r,1/60));a.after&&a.after(d)}
// both hands close on a shaft: c a point on it, d its direction, r its thickness. A hand further off than REACH lets go
const REACH=.30,x_=V(),f_=V(),n_=V(),p_=V(),M4=new T.Matrix4(),Z=V(0,0,1),Y=V(0,1,0),X=V(-1,0,0);
export function wrap(a,c,d,r){a.g.updateMatrixWorld(true);for(let s=0;s<2;s++){const n=s?'LeftHand':'RightHand',b=a.b[n],h=a.at(n),on=c.clone().addScaledVector(d,h.clone().sub(c).dot(d)),w=ease(clamp((REACH-on.distanceTo(h)/a.g.scale.y)/.06,0,1));if(w<=0)continue;const sc=b.getWorldScale(v0).x*100,hole=V(...a.k.W.hole[s]);
    for(let i=0;i<2;i++){b.getWorldQuaternion(q0);x_.copy(Z).applyQuaternion(q0);const sg=x_.dot(d)<0?-1:1;x_.copy(d).multiplyScalar(sg);f_.copy(a.at(n)).sub(a.at(s?'LeftForeArm':'RightForeArm'));f_.addScaledVector(d,-f_.dot(d));if(f_.lengthSq()<1e-6)f_.copy(Y).applyQuaternion(q0);f_.normalize();n_.copy(f_).cross(x_);M4.makeBasis(n_,f_,x_);q1.setFromRotationMatrix(M4);
      p_.copy(hole).multiplyScalar(sc).applyQuaternion(q1);v1.copy(on).sub(p_);hand(a,s?1:-1,v1,i?1:w);b.parent.getWorldQuaternion(q2);b.quaternion.slerp(q2.invert().multiply(q1),w);b.updateMatrixWorld(true)}}}
// the phoenix-winged crown of the old story: a small gold crown that sits on top of his hair, a red stone in front, a wing at
// each side and two long pheasant feathers that lag behind when he moves. Its foot is at 0
const gold_=()=>P.mat(`vec3 e=normalize(uEye-vW);float k=.5+.5*dot(n,uSun),m=max(vC.r-vC.b,0.)*step(.3,vC.g),s=pow(max(dot(n,normalize(e+uSun)),0.),26.),t=pow(max(dot(n,normalize(e+vec3(.3,1.,.1))),0.),9.),w=.5+.5*reflect(-e,n).y;
vec3 c=vC.rgb*mix(mix(uShade*1.35+.05,uLit,k),vec3(1.)*mix(.42,1.25,smoothstep(.25,.85,w)),m*.55);c+=vec3(1.,.88,.55)*(s*.75+t*.28)*(m+.12);o=vec4(c,1.);`,{side:T.DoubleSide});
const at=(x=0,y=0,z=0,ry=0,sx=1,sy=sx,sz=sx,rx=0,rz=0)=>new T.Matrix4().compose(V(x,y,z),new T.Quaternion().setFromEuler(new T.Euler(rx,ry,rz,'YXZ')),V(sx,sy,sz));
// a leaf of metal (or a feather): a strip along a curve, w wide at each point, bowed by b
const strip=(pts,w,b=0,n=14,m=4)=>{const c=new T.CatmullRomCurve3(pts),g=new T.PlaneGeometry(1,1,m,n),q=g.attributes.position,side=V(),up=V(),t=V();for(let j=0;j<=n;j++){const u=j/n,o=c.getPoint(u);c.getTangent(u,t);up.set(pts.nx??0,pts.ny??0,pts.nz??1);side.crossVectors(t,up).normalize();up.crossVectors(side,t).normalize();for(let i=0;i<=m;i++){const a=i/m*2-1,k=w(u)*a;q.setXYZ(j*(m+1)+i,o.x+side.x*k+up.x*b*(1-a*a),o.y+side.y*k+up.y*b*(1-a*a),o.z+side.z*k+up.z*b*(1-a*a))}}g.computeVertexNormals();return g};
export function crown(par,plumes=1){const C=P.C,G=C('#d9982f'),H=C('#f6c763'),D=C('#8a5817'),R=C('#b3202a'),b=new B(),lathe=(a,n=40)=>new T.LatheGeometry(a.map(([x,y])=>new T.Vector2(x,y)),n),leaf=u=>Math.pow(Math.sin(PI*Math.min(1,.16+u*.84)),.8);
  // the foot, with a beaded edge, and the cup that rises from it
  b.add(lathe([[.030,-.004],[.0415,-.004],[.0440,-.001],[.0440,.004],[.0405,.0065],[.0385,.0085],[.0400,.0115],[.0385,.0140],[.036,.0145]]),null,G);
  for(let i=0;i<26;i++){const a=i/26*PI*2;b.add(new T.SphereGeometry(.0027,8,6),at(Math.sin(a)*.0412,.0102,Math.cos(a)*.0412),H)}
  b.add(lathe([[.036,.012],[.0345,.022],[.0315,.034],[.027,.046],[.0205,.057],[.012,.0645],[.004,.0675],[0,.068]]),null,D);
  // eight leaves round the cup, the front one tall, their tips turned out
  for(let i=0;i<8;i++){const a=i/8*PI*2,f=i==0,h=f?.074:i%2?.046:.056,p=[V(0,.010,.0375),V(0,h*.42,.0385),V(0,h*.78,f?.033:.034),V(0,h,f?.0385:.0425)];b.add(strip(p,u=>(f?.0150:.0125)*leaf(u),.0035),at(0,0,0,a),G);b.add(strip(p.map(q=>V(q.x,q.y*.94+.001,q.z+.0036)),u=>.0016*leaf(u),.001,12,2),at(0,0,0,a),H)}
  // curls either side of the stone, the stone in its setting, the flame on top
  for(const s of[-1,1])b.add(new T.TorusGeometry(.0062,.0021,8,20,4.9),at(s*.0135,.0205,.0405,s*.32,1,1,1,0,s>0?-.9:PI+.9-1.76),H);
  b.add(new T.TorusGeometry(.0072,.0021,10,24),at(0,.030,.0425,0,1,1.25,1,-.02),H).add(new T.SphereGeometry(.0066,16,12),at(0,.030,.0425,0,1,1.25,.62),R);
  b.add(lathe([[0,.064],[.0066,.066],[.0075,.070],[.0045,.0745],[.0062,.080],[.0070,.085],[.0050,.092],[.0018,.100],[0,.104]],20),null,H);
  // wings: four feathers of gold that sweep up and back at each side
  for(const s of[-1,1])for(let i=0;i<4;i++){const l=.030+.0095*i,p=[V(s*.034,.012+.004*i,-.004*i),V(s*(.050+.001*i),.016+.008*i,-.004-.005*i),V(s*(.0565+.0015*i),.020+l*.62,-.010-.007*i),V(s*(.0535+.004*i),.022+l,-.018-.009*i)];p.nx=s;p.nz=.15;b.add(strip(p,u=>.0070*leaf(u)*(1-.35*u),.0022),null,i%2?G:H)}
  const o=mesh(b.geo().scale(.9,.9,.9),gold_(),par,1);o.plume=[];if(!plumes)return o;
  // the feathers: a red silk stem, green down, then a long barred quill that arches over and back
  const red=C('#c22a30'),deep=C('#7c1620'),green=C('#7f9a4a'),tan=C('#c99a55'),dark=C('#5a3a1e'),pale=C('#ead9a8');
  for(const s of[-1,1]){const q=new B();for(let i=0;i<4;i++)q.add(lathe([[.0025,.0115],[.0046,.0075],[.0062,.0025],[.0066,0],[.0045,.0005]],16),at(0,.008+i*.0105,0,0,1-.07*i,1,1-.07*i),i%2?deep:red);
    const c=[V(0,.045,0),V(s*.010,.10,-.004),V(s*.028,.20,-.018),V(s*.055,.285,-.062),V(s*.085,.305,-.130),V(s*.108,.262,-.196),V(s*.118,.185,-.232)];c.nx=s*.25;c.nz=1;c.ny=.25;
    for(const[k,l]of[[-1,.052],[1,.052],[0,.066]]){const p=[V(0,.044,0),V(k*.006,.044+l*.4,.002),V(k*.010,.044+l*.8,.001),V(k*.015,.044+l,-.004)];q.add(strip(p,u=>.0105*leaf(u)*(1-.3*u),.002),null,k?green:C('#9db35f'))}
    const g=strip(c,u=>(.0098-.0066*u)*(u<.04?u/.04:1)*(u>.95?Math.sqrt((1-u)/.05):1)+.0003,.0012,72,4),from=q.c.length/4;q.add(g,null,tan);for(let j=0;j<=72;j++)for(let i=0;i<5;i++){const v=(from+j*5+i)*4,e=i==2?pale:j%5==0?dark:j%5==1?C('#8a5c2c'):tan;q.c[v]=e.r;q.c[v+1]=e.g;q.c[v+2]=e.b}
    const m=mesh(q.geo(),o.material,o,1);m.position.set(s*.027,.018,-.0125);m.base=new T.Quaternion().setFromEuler(new T.Euler(-.10,0,-s*.20));m.quaternion.copy(m.base);m.s=s;o.plume.push(m)}
  o.sw=[0,0,0,0];return o}
const e0=new T.Euler(),c0=V();
// the feathers swing after the head: two springs, one to the side and one forward, driven by how fast the crown changes its way
export function sway(o){if(!o.plume?.length)return;const t=P.U.uT.value,d=clamp(t-(o.t??t),0,.05);o.t=t;if(!d)return;c0.set(0,.25,0).applyQuaternion(o.quaternion).add(o.position);if(!o.was||o.was.distanceTo(c0)>1){o.was=c0.clone();o.sw.fill(0)}q0.copy(o.quaternion).invert();v0.copy(c0).sub(o.was).divideScalar(d).applyQuaternion(q0);o.was.copy(c0);const w=o.sw;for(let n=Math.ceil(d*120),h=d/n;n--;)for(let i=0;i<2;i++){const go=clamp((i?v0.z:v0.x)*.16,-.32,.32);w[i+2]+=((go-w[i])*70-w[i+2]*6)*h;w[i]+=w[i+2]*h}
  for(const m of o.plume){e0.set(-w[1]+.018*Math.sin(t*1.7+m.s),0,w[0]+.022*Math.sin(t*1.3+m.s*.8));m.quaternion.setFromEuler(e0).multiply(m.base)}}
