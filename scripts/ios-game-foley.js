// Recorded sounds for what the picture shows: foley(name, how loud) plays one, or
// returns false so that the made one plays instead (no sound yet, or a file that failed).
// Each part: its file, how many takes of it there are (0: one file, no number), its level.
const FOLEY={step:[['grass',5,.22]],swing:[['swish',3,.4]],hit:[['wood',3,.55],['punch',3,.9]],clang:[['metal',3,.6]],boom:[['rumble0',0,1.3],['rock',2,.9]],splash:[['splash0',0,.9]],gong:[['gong0',0,.7]]},TAKES={},LAST={},SAID={};
function foleyLoad(){for(const P of Object.values(FOLEY))for(const[n,c]of P)for(let i=0;i<(c||1);i++){const f=c?n+i:n;fetch('foley-'+f+'.mp3').then(r=>r.arrayBuffer()).then(b=>new Promise((y,x)=>ac.decodeAudioData(b,y,x))).then(b=>TAKES[f]=b).catch(e=>console.warn('foley',f,e?.message))}}
export function foley(name,k=1){if(!ac)return false;if(S.mute)return true;const L=FOLEY[name].map(([n,c,v])=>{let i=Math.random()*c|0;if(c>1&&i==LAST[n])i=(i+1)%c;LAST[n]=i;return[TAKES[c?n+i:n],v,c]});if(!L.every(q=>q[0]))return false;
if(ac.currentTime-SAID[name]<.04)return true;SAID[name]=ac.currentTime; // three foes struck by one swing make one sound
for(const[b,v,c]of L){const s=ac.createBufferSource(),g=ac.createGain();s.buffer=b;if(c)s.playbackRate.value=.92+.16*Math.random();g.gain.value=v*Math.min(1.2,k);s.connect(g).connect(ac.destination);s.start()}return true}
