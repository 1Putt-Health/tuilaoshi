P.mat(`vec2 q=vW.xz;float d=distance(vW,uEye),w=nz(q*.12).g,w2=nz(q*.7+3.).g,w3=nz(q*3.1).g,big=nz(q*.035+8.).g;
// the wind's ripples: a soft back, a steep dark front. They lean the light as well as the colour, and lie flat where it is steep or trodden
float ph=(q.y*.95+q.x*.30+w*3.4+w2*.8+.12*w3)*2.3,f=fract(ph),fw=fwidth(ph),am=smoothstep(.34,.60,nz(q*.21+1.).g*.6+w2*.4)*smoothstep(.34,.10,fw)*smoothstep(.80,.93,n.y),cr=smoothstep(.0,.72,f)*smoothstep(1.,.80,f),fr=smoothstep(.74,.86,f)*smoothstep(1.02,.90,f);
vec3 a=mix(vec3(.66,.50,.31),vec3(.86,.71,.47),w*.55+w2*.25+big*.25);a*=1.+am*(.10*cr-.11*fr);
float gr=fract(sin(dot(floor(q*70.),vec2(12.9898,78.233)))*43758.5453);a*=1.+(gr-.5)*.16*smoothstep(7.,2.,d);a*=.93+.14*w3;
// small stones blown clear
vec2 c=floor(q*2.6),k=fract(q*2.6)-.5;float h=fract(sin(dot(c,vec2(41.3,289.1)))*43758.5),h2=fract(h*77.7);vec2 o2=vec2(h2-.5,fract(h*191.)-.5)*.6;float R_=.05+.09*h2,pd=length((k-o2)*vec2(1.,1.25)),st=step(.93,h)*smoothstep(16.,9.,d);a=mix(a,a*.74,st*smoothstep(R_*1.7,R_*.8,length((k-o2)*vec2(1.,1.25)+uSun.xz*.05)));a=mix(a,mix(vec3(.74,.60,.44),vec3(.92,.80,.62),h2)*(1.05-.38*smoothstep(-.02,.06,dot(k-o2,uSun.xz*-.6))),st*smoothstep(R_,R_*.75,pd));
// where the slope is steep the bank below the sand shows in layers
float stp=smoothstep(.88,.66,n.y),y=vW.y*1.6+1.4*w,by=fract(y),bd=fract(sin(floor(y)*12.9898)*43758.5);a=mix(a,mix(vec3(.47,.34,.24),vec3(.60,.45,.31),bd)*(.82+.34*w2)*(1.-.22*smoothstep(.80,1.,by)),stp);
a=mix(a,vec3(.50,.52,.30)*(.8+.4*w2),(1.-vC.a));
vec3 nn=normalize(n+vec3(.28,0.,.95)*am*(.12*cr-.26*fr));float l=smoothstep(-.12,.55,dot(nn,uSun)+(w2-.5)*.22)*shd(vW+vec3(0.,.05,0.),2.);
vec3 v=normalize(uEye-vW);float sp=step(.992,gr)*smoothstep(6.,2.,d)*l;vec3 cc=a*mix(uShade*1.14,uLit*1.05,l)+a*vec3(.16,.07,.01)*l*(1.-l)*2.+uLit*sp*.22;o=vec4(haze(cc,vW),1.);`)
