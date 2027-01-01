// ---- rocks that broke and weathered: flat faces with worn edges, and a few thick layers of different hardness. They
// keep the old rock's size and its walkable top, so nothing that stands on them or bumps into them notices. Thin lines
// and cracks are the paint's work (STRATA in paint.js). Colour: lighter where an edge sticks out, darker in the folds
function rock8(s,d,flat){const old=(reseed(s),Array.from({length:17},()=>{const v=V3(R(-1,1),R(-.8,1),R(-1,1)).normalize();return[v,R(.72,.97)]})),
  cut=(reseed(s+500),Array.from({length:12},(_,i)=>{const a=i*2.4+R(-.5,.5),y=i<8?R(-.20,.40):R(.5,.95),c=Math.sqrt(1-y*y);return[V3(Math.cos(a)*c,y,Math.sin(a)*c),R(.70,.93)]})),
  soft=(v,l,K)=>{let q=Math.exp(-K);for(const[n,k]of l){const t=v.dot(n);if(t>.05)q+=Math.exp(-K*k/t)}return-Math.log(q)/K},h=q=>{const t=Math.sin(q*12.9898+78.233)*43758.5453;return t-Math.floor(t)},
  tx=R(-.25,.25),tz=R(-.25,.25),LN=R(2.3,2.9);
  const shape=v=>{const r0=(soft(v,old,17)+.045)*(1+(vn(v.x*2.2+s,v.y*2.2+v.z*1.7)-.5)*.12),r1=Math.min(soft(v,cut,62)+.015,r0*1.07)*(1+.16*ss(-.15,-.62,v.y)*(1-ss(-.75,-.98,v.y))),y=(v.y+v.x*tx+v.z*tz)*LN+(vn(v.x*1.5+s,v.z*1.5+v.y*.4)-.5)*1.1+40,i=Math.floor(y),k=ss(.70,1,y-i),side=(1-ss(.45,.78,v.y))*ss(-.85,-.5,v.y);
    return lerp(r0,r1,.10+.88*side)-side*.19*(lerp(h(i*7.3+s),h(i*7.3+7.3+s),k)-.35)};
  const g=weld(new T.IcosahedronGeometry(1,d)),p=g.attributes.position,N=p.count,v=V3();for(let i=0;i<N;i++){v.fromBufferAttribute(p,i);v.multiplyScalar(shape(v));p.setXYZ(i,v.x,v.y*flat,v.z)}g.computeVertexNormals();
  const ix=g.index.array,nr=g.attributes.normal;let e=new Float32Array(N);const mean=(a,m)=>{const o=new Float32Array(N*m),c=new Float32Array(N);for(let i=0;i<ix.length;i+=3)for(let k=0;k<3;k++){const A=ix[i+k],B_=ix[i+(k+1)%3];c[A]++;for(let j=0;j<m;j++)o[A*m+j]+=a[B_*m+j]}for(let i=0;i<N;i++)for(let j=0;j<m;j++)o[i*m+j]/=c[i]||1;return o};
  const q1=mean(mean(p.array,3),3);for(let i=0;i<N;i++)e[i]=((p.getX(i)-q1[i*3])*nr.getX(i)+(p.getY(i)-q1[i*3+1])*nr.getY(i)+(p.getZ(i)-q1[i*3+2])*nr.getZ(i))*d*d;
  const mid=e.slice().sort()[N>>1];e=mean(e.map(x=>clamp((x-mid)*.16,-.34,.26)),1);const q=new B().add(g,null,WH,1).geo(),col=q.attributes.col;for(let i=0;i<N;i++){const k=.97+e[i];col.setXYZW(i,k,k,k*(.97+.03*k),clamp(.35+(p.getY(i)+.2)*1.3,0,1))}return q}
// a mountain of old limestone: buttresses and gullies down its sides, ledges where grass holds on, a broken top.
// pr is the old mountain's outline, [radius, height, how rough], from the top down, and the new one stays close to it
function peak8(s,pr){reseed(s);const S=66,N=44,p=[],ix=[],c=[],f=[R(0,9),R(0,9),R(0,9)],q=pr.slice().sort((a,b)=>a[1]-b[1]),at=y=>{for(let i=1;i<q.length;i++)if(y<=q[i][1]){const t=(y-q[i-1][1])/(q[i][1]-q[i-1][1]||1);return lerp(q[i-1][0],q[i][0],ss(0,1,t)*.5+t*.5)}return q.at(-1)[0]},y0=q[0][1],rid=x=>1-Math.abs(2*x-1);
  for(let j=0;j<=N;j++)for(let i=0;i<S;i++){const a=i/S*6.28319,X=Math.cos(a),Z=Math.sin(a),t=j/N,y=lerp(y0,1,1-Math.pow(1-t,1.25)),w=ss(1,.90,y),
    b1=rid(vn(X*1.7+f[0]+y*.5,Z*1.7+f[1])),b2=rid(vn(X*4.1+f[1]-y*.8,Z*4.1+f[2]+y*1.1)),b3=vn(X*9+f[2],Z*9+y*9),
    l=(y+.05*(vn(X*1.3+f[2],Z*1.3)-.5))*7.5+f[0],k=l-Math.floor(l),led=(ss(0,.16,k)-k)*.5,
    r=at(Math.min(y,1))*(1+w*(.34*(b1-.62)+.17*(b2-.6)+.08*(b3-.5)-.15*led*ss(.1,.3,y)));
    p.push(X*r,y-.16*ss(.6,1,y)*(1-vn(X*1.9+f[1],Z*1.9+f[0]))*w,Z*r);const d=clamp(.72+.42*(b1-.35)+.25*(b2-.5),.5,1.12);c.push(d,d,d*.99,clamp(.55+.6*ss(.10,.30,k)*(1-ss(.5,.9,k))+.5*ss(.7,1,y),0,1))}
  for(let j=0;j<N;j++)for(let i=0;i<S;i++){const a=j*S+i,b=j*S+(i+1)%S;ix.push(a,a+S,b,b,a+S,b+S)}const g=new T.BufferGeometry();g.setAttribute('position',new T.Float32BufferAttribute(p,3));g.setIndex(ix);g.computeVertexNormals();const o=new B().add(g,null,WH,1).geo();for(let i=0;i<c.length/4;i++)o.attributes.col.setXYZW(i,c[i*4],c[i*4+1],c[i*4+2],c[i*4+3]);return o}
