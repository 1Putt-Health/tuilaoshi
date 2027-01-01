${HQ?`if(up<.98){vec3 sb=pow(abs(n),vec3(3.));sb/=sb.x+sb.z+.001;float sd=(1.-up)*(1.-smoothstep(.55,.85,n.y))*smoothstep(60.,22.,distance(vW,uEye)),L=q.y*.80+.9*sin(q.y*.53+1.7*nz(q.xz*.05).g)+2.6*nz(q.xz*.07+q.y*.03).g+.65*nz(q.xz*.33+q.y*.15).g,f=fract(L),fw=fwidth(L)+.001,on=smoothstep(.46,.66,nz(q.xz*.31+floor(L+.5)*.37).g),e=f>.5?f-1.:f,ln=smoothstep(.035+fw,.0,abs(e))*on,sh=e<0.?smoothstep(-.42,.0,e):0.,hi=e>0.?smoothstep(.16,.02,e):0.;
float cx=nz(vec2(q.z*.42+2.,q.y*.075)).g,cz=nz(vec2(q.x*.42+7.,q.y*.075)).g,cf=.018+1.2*fwidth(cx)*sb.x+1.2*fwidth(cz)*sb.z,ck=sb.x*smoothstep(cf,.0,abs(cx-.5))+sb.z*smoothstep(cf,.0,abs(cz-.5));ck*=smoothstep(.40,.60,nz(q.xz*.17+q.y*.13+3.).g);
float bed=fract(sin(floor(L)*12.9898)*43758.5);r*=mix(1.,.86+.24*bed,sd*.8)*(1.-.34*sd*ln)*(1.-.26*sd*sh*(.35+.65*on))*(1.+.20*sd*hi*on)*(1.-.32*sd*ck);r=mix(r,r*vec3(1.08,1.0,.90),sd*bed*.7);}
#ifdef DRY
#define MS .10
{vec3 dr=vec3(dot(r,vec3(.33)));float ds=up*smoothstep(-.35,.35,nz(q.xz*.8).g-.25);r=mix(dr,r,.55)*vec3(1.16,.90,.64);r=mix(r,vec3(.80,.66,.44)*(.86+.26*nz(q.xz*2.1).g),ds*.85);up=0.;}
#else
#define MS .75
#endif
`:"\n#define MS .75\n"}
