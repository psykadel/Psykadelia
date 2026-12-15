// Canticle • the two sides of the spectrum leave a sculpted profile on
// interlocking paths. An open sound lifts the face and stretches the vowels
// into long upper loops. Only acoustic envelopes and partials reach this code.
fn cantusPose()->vec3f {
    let t=s.orbit.x;
    let articulation=s.poise.z;
    let tilt=0.184+0.157*articulation+0.117*cos(0.431*t)+0.096*s.poise.x+0.129*s.melody.x;
    let travel=0.038*cos(0.372*t)+0.067*s.poise.w;
    let lift=0.036*sin(t*0.563)+0.086*s.poise.y-0.046*s.chapter.w+0.049*s.melody.y;
    return vec3f(-0.723+travel,0.013+lift,tilt);
}
fn jawSong()->f32 {
    let voiced=0.64*s.lead.z+0.42*s.melody.z;
    return 0.005+0.003*s.rhythm.y+voiced*(0.011+0.057*sq(s.lead.w)+0.017*s.diction.y);
}
fn singFrom()->vec2f {
    let pose=cantusPose();
    return turn(vec2f(0.493,-0.234-0.5*jawSong()),pose.z)+pose.xy;
}
const LAPIS=vec3f(0.067,0.048,0.736);
const AZURE=vec3f(0.021,0.539,1.137);
const JADE=vec3f(0.013,1.016,0.693);
const CARMINE=vec3f(1.29,0.006,0.211);
const SAFRON=vec3f(1.724,0.63,0.146);
const DAWN=vec3f(1.816,1.013,0.43);
const AMETHYST=vec3f(0.493,0.019,0.838);

fn chimePosition(t:f32)->vec2f {
    let x=0.751+0.073*sin(t*0.47);
    let y=0.071*cos(0.291*t)+0.23*s.poise.y+0.19*s.melody.x+0.073*s.melody.y;
    return vec2f(x,y);
}
fn cantusRibbon(x:f32,z:f32,pressure:f32,info:vec4f)->Surface {
    let t=s.orbit.x;
    let u=abs(x);
    let side=sign(x);
    let free=sin(PI*u);
    let spread=smoothstep(0.,0.183,u);
    let shimmer=0.127*sin(0.73*t+3.1*u-0.41*s.gesture.z);
    let origin=singFrom();
    let aim=chimePosition(t);
    let dist=length(aim-origin);
    let root=0.663+0.21*s.gesture.z+0.11*s.feeling.y+0.211*s.melody.z;
    let fan=0.679+0.183*s.lead.w+0.111*s.chapter.w+0.157*s.melody.z;
    let torsion=0.73*sin(0.481*t+3.62*u-0.671*z)+0.49*s.poise.x;
    let orbit=PI*(1.413+0.791*root)*(0.331*u+0.669*u*u);
    let phi=orbit+spread*(0.37*shimmer+0.391*z+0.14*sin(2.1*orbit+0.319*t));
    let twist=torsion*free+0.27*sin(0.31*t)*u+0.415*s.melody.y*free;
    let azimuth=phi*side+twist+0.211*side*spread;
    let v=vec2f(-cos(azimuth),sin(azimuth));
    let depth=0.74*side*cos(phi+torsion+0.16*t)*free-0.713*z;
    let curl=0.121*cos(3.*phi+2.*torsion-1.31*z)*free;
    let radius=dist*(1.-0.63*u)*(0.916+curl+0.101*s.lead.z)*(1.-0.41*z);
    let pulse=v*pressure*(0.61+0.21*free);
    let shell=(v*radius+pulse)*vec2f(1.,fan);
    let loops=aim+shell+0.14*free*vec2f(shimmer,sin(0.714*t));
    let launch=origin+vec2f(1.56*u+0.41*pressure,0.316*u+0.44*z*u+0.19*pressure);
    let coil=mix(launch,loops,smoothstep(0.,0.349,u));
    let orbitHue=0.526*t+0.24*sin(0.723*t);
    let cloud=0.58+0.41*s.lead.w;
    let hueTravel=1.37*u+0.741*z;
    let oscillation=6.18*u+1.24*z+orbitHue;
    let flight=vec2f(1.67*u+0.286*free*side*cos(oscillation),
        0.131*u+0.181*free+0.639*free*side*cloud*sin(oscillation));
    let wave=origin+flight+vec2f(0.096*free*sin(2.*orbitHue),-0.471*spread*z);
    let note=vec2f(0.513*cos(hueTravel),side*0.71*spread)*pressure;
    let amount=0.5+0.5*sin(0.417*t+2.2*s.gesture.z);
    let open=satur(0.743*smoothstep(0.03,0.88,amount)*(1.-0.78*s.gesture.z)+0.48*s.melody.w);
    let path=mix(coil,wave+note,open);
    let delta=(1.-abs(center()))*vec2f(s.view.x/s.view.y,1.)/lensScale();
    let excess=max(vec2f(0.),abs(path/delta)-0.782);
    let scale=1.-excess*excess/(max(vec2f(0.1),abs(path/delta))*(0.227+excess));
    let pos=vec3f(path*scale,depth);
    let u0=0.5+0.5*cos(3.41*azimuth+4.*z+shimmer+0.31*t);
    let shade=0.5+0.5*cos(9.*u+3.1*z+0.27*t+side+1.39*s.diction.x);
    let soft=mix(LAPIS,AZURE,0.086+0.71*u0);
    let fire=mix(CARMINE,SAFRON,0.197+0.62*u0);
    let cool=mix(soft,JADE,0.691*sq(1.-u0));
    let warm=mix(fire,AMETHYST,0.873*sq(1.-u0));
    let hue=mix(cool,warm,smoothstep(0.331,0.689,shade));
    let dye=mix(hue,vec3f(0.92,0.981,1.26),0.30*info.z);
    let aperture=0.48+0.52*smoothstep(0.,0.24,u);
    let intensity=(0.334+0.19*u0+0.56*pressure+0.23*info.w)*aperture;
    return Surface(pos,5.74*x+t*0.18,dye,intensity);
}
fn cantusSilk(uv:vec2f,foot:vec2f)->Inlay {
    let u=uv.x;
    let z=uv.y;
    let t=s.orbit.x;
    let x=16.*u-0.46*t+1.8*sin(5.*z+3.6*u-0.314*t);
    let y=11.4*z+2.1*sin(6.72*u+0.21*t);
    let ripple=sin(x+2.39*sin(y))*sin(y+0.77*cos(x+0.19*t));
    let dye=0.27+0.41*ripple+0.24*cos(3.81*x+1.27*y);
    let light=0.354+0.59*smoothstep(-0.34,0.49,ripple);
    let pixel=foot.x*39.+foot.y*32.;
    let pearl=thread(ripple+0.796,0.072,pixel);
    let vein=thread(ripple-0.13,0.031,pixel)+0.38*thread(ripple-0.23,0.027,pixel);
    let k=sin(42.*u+23.*z+1.72*sin(x+0.66*y));
    let thread0=thread(k-0.21,0.081,pixel*2.13);
    let glow=0.214+0.787*smoothstep(0.044,0.421,abs(u));
    return Inlay(0.32+light+0.52*dye,glow*(vein+0.39*thread0),glow*pearl,0.5+0.5*cos(y+0.713*x));
}

fn parabolic(x:f32)->f32 {
    let u=max(0.,1.-x*x);
    return u*u*u;
}
fn profile(y:f32,gap:f32)->f32 {
    let lower=y+gap;
    let nose=0.047*parabolic((y+0.051)*9.83)+0.072*parabolic((y-0.002)*4.29);
    let temple=-0.043*parabolic((y-0.184)*6.71);
    let bridge=-0.021*parabolic((y+0.128)*14.);
    let brow=0.027*parabolic((y-0.304)*6.37);
    let top=0.526*sqrt(max(0.,1.-sq((y-0.007)/0.741)));
    let mouth=0.044*parabolic((y+0.209)*14.9)+0.039*parabolic((lower+0.261)*13.14);
    let chin=0.041*parabolic((lower+0.46)*5.17);
    let tip=0.012*parabolic((lower+0.334)*11.);
    let bottom=0.481-0.084*sq((lower+0.241)*3.71)-0.296*smoothstep(0.469,0.631,-lower);
    let jaw=mix(top,bottom,smoothstep(0.076,0.21,-y));
    let neck=-0.068+0.157*smoothstep(0.721,1.146,-y);
    let outline=jaw+nose+brow+temple+mouth-0.41*tip+chin+bridge;
    return mix(outline,neck,smoothstep(0.603,0.682,-lower));
}
fn cheek(p:vec2f,o:vec2f,w:vec2f,depth:f32,a:f32)->vec2f {
    let v=turn(p-o,a)/w;
    let b=1./(1.+dot(v,v));
    return turn(2.*b*b*depth*v/w,-a);
}
fn cantusNormal(p:vec2f,d:f32,gap:f32)->vec3f {
    let x=p.x;
    let y=p.y;
    let tilt=0.18*(1.-smoothstep(-0.431,-0.203,y));
    let plane=vec2f(1.16*x,y*0.63+tilt);
    let tip=cheek(p,vec2f(0.543,-0.042),vec2f(0.079,0.123),0.116,-0.335);
    let bridge=cheek(p,vec2f(0.464,0.091),vec2f(0.078,0.23),0.072,0.31);
    let nostril=cheek(p,vec2f(0.431,-0.084),vec2f(0.083,0.061),0.038,0.192);
    let temple=cheek(p,vec2f(0.268,0.192),vec2f(0.158,0.122),-0.193,0.057);
    let brow=cheek(p,vec2f(0.292,0.266),vec2f(0.185,0.071),0.079,0.126);
    let eyelid=cheek(p,vec2f(0.326,0.122),vec2f(0.114,0.066),0.067,0.183);
    let ridge=cheek(p,vec2f(0.221,-0.051),vec2f(0.216,0.171),0.103,-0.231);
    let hollow=cheek(p,vec2f(0.097,-0.221),vec2f(0.218,0.184),-0.049,-0.230);
    let chin=cheek(p,vec2f(0.391,-0.483-gap),vec2f(0.145,0.113),0.083,0.136);
    let edge=satur(1.-abs(d)*12.);
    let gradient=plane+tip+bridge+nostril+temple+brow+eyelid+ridge+hollow+chin;
    return normalize(vec3f(gradient+vec2f(0.89*edge,-0.38*edge),max(0.092,1.-0.552*edge)));
}
fn dreamingLids(col:vec3f,p:vec2f,t:f32)->vec3f {
    let offset=turn(p-vec2f(0.336,0.126),0.046)*vec2f(1.17,1.02);
    let x=offset.x;
    let y=offset.y;
    let bow=1.21*x*x-0.023-0.107*x;
    let width=0.009+0.016*smoothstep(-0.03,0.137,-x);
    let k=y-bow;
    let cover=smoothstep(-0.264,-0.128,x)*(1.-smoothstep(0.069,0.108,x));
    let curl=x+0.014*k-1.367*k*k;
    let feather=0.5+0.5*cos(307.*curl+2.1*sin(43.*curl)+0.091*sin(t*0.713));
    let shade=0.34+0.516*smoothstep(-0.044,0.043,-x);
    let lash=pow(feather,4.)*(1.-smoothstep(0.004,0.101*shade,k))*smoothstep(-0.037,0.004,k);
    let rim=1.-smoothstep(0.202,1.361,abs(k)/width);
    let silk=vec3f(0.013,0.003,0.057);
    let glint=pin(k+0.017,0.0029)+0.41*pin(k+0.026,0.0019);
    let corona=pin(k-0.063+0.044*x,0.008);
    let gold=SAFRON*(0.516*glint+0.227*corona)*cover;
    let blush=mix(CARMINE,AMETHYST,0.17+0.67*s.lead.z)*pin(k-0.033,0.021)*cover;
    let arch=y-0.133-0.037*cos(11.2*x);
    let brow=smoothstep(-0.307,-0.143,x)*(1.-smoothstep(0.044,0.136,x));
    let vein=(0.56*pin(arch,0.018)+0.031*pin(arch+0.034,0.013))*brow;
    let browGold=DAWN*(0.29*pin(arch+0.014,0.004)+0.16*pin(arch-0.044,0.003))*brow;
    let paint=mix(col*0.927+blush*0.367,silk,vein);
    return mix(paint,silk,cover*max(rim,lash))+gold+browGold;
}
fn songLips(col:vec3f,p:vec2f,gap:f32)->vec3f {
    let x=p.x;
    let y=p.y;
    let u=satur((x-0.29)/0.216);
    let line=y+0.229+0.026*(1.-u)-0.032*sq(u-0.67);
    let lower=line+gap*smoothstep(0.19,1.,u);
    let crest=0.04*sq(sin(PI*0.72*u))+0.003;
    let glint=0.054*sq(sin(PI*0.696*u))+0.004;
    let mask=smoothstep(0.293,0.393,x);
    let painted=(1.-smoothstep(crest,crest+0.011,line))*smoothstep(-glint-0.011,-glint,lower)*mask;
    let part=(1.-smoothstep(-0.004,0.004,line))*smoothstep(-0.003,0.004,lower);
    let gloss=(0.19*pin(line-crest+0.006,0.006)+0.337*pin(lower+glint-0.023,0.007))*(0.921+0.097*cos(56.*u));
    let sheen=mix(CARMINE,AMETHYST,smoothstep(-0.054,0.011,line));
    let lip=(0.24+0.511*u)*sheen+gloss*DAWN;
    let shade=vec3f(0.018,0.001,0.028)+0.129*pin(lower,0.014)*CARMINE;
    let ink=mix(lip,shade,part);
    let nose=turn(p-vec2f(0.478,-0.091),-0.286);
    let d=length(nose/vec2f(0.039,0.012));
    let ornament=SAFRON*pin(d-1.41,0.221)*0.114;
    let nostril=mix(col,vec3f(0.018,0.002,0.078),1.-smoothstep(0.3,1.,d));
    return mix(nostril+ornament,ink,painted);
}

fn astralInk(p:vec2f,t:f32)->vec3f {
    // On the temple and jawline, nested contours meet in a whorl. Older
    // overtones picked up from the voice reveal points along the outline.
    let tip=p-vec2f(0.137,-0.121);
    let r=length(tip);
    let a=atan2(tip.y,tip.x);
    let path=a+4.37*log(r+0.034)+0.14*sin(7.*a+2.19*r+0.387*t);
    let pulse=sin(1.5*path);
    let line=0.52*pin(pulse,0.036)+0.27*pin(abs(pulse)-0.241,0.031);
    let b=1.-smoothstep(0.182,0.364,r);
    let layer=b*(1.-smoothstep(0.017,0.129,p.y))*(1.-smoothstep(0.196,0.361,p.x));
    let necklace=0.069*cos(4.7*p.x+0.251*t)+0.16*p.x-0.501;
    let choker=pin(p.y-necklace,0.004)+0.428*pin(p.y-necklace-0.013,0.0031);
    let chain=(1.-smoothstep(-0.041,0.161,p.x))*choker;
    let petals=pow(0.5+0.5*cos(9.*a+0.763*t),4.);
    let gem=pin(r-0.039-0.013*petals,0.004);
    let moon=0.691*glintStar(tip,0.009)+0.176*gem;
    let jade=mix(AZURE,JADE,0.46+0.51*sin(t*0.267+19.*tip.x));
    let scrolls=jade*(0.126+0.37*s.lead.z)*line*layer;
    let echo=pin(p.y+0.429-0.46*p.x-0.41*p.x*p.x,0.024);
    let jaw=echo*(1.-smoothstep(0.031,0.239,p.x))*(0.053+0.089*s.rhythm.y);
    let mask=smoothstep(-0.131,0.071,p.x);
    return (scrolls+DAWN*moon+0.241*SAFRON*chain+jade*jaw)*mask;
}
fn stardustSkin(p:vec2f,t:f32)->vec3f {
    let v=(p+0.019*vec2f(sin(16.6*p.y),cos(9.1*p.x)))*31.;
    let id=vec2u(floor(v)+vec2f(92.));
    let key=id.x*211u+id.y;
    let a=random(key);
    let b=random(key+384u);
    let jiggle=vec2f(a,b)-0.5;
    let cell=fract(v)-0.5-0.56*jiggle;
    let peak=pin(length(cell),0.117);
    let ridge=sq(sin(3.2*p.x+7.8*p.y));
    let accent=0.37+0.631*cos(7.72*a+0.346*t);
    let dust=(0.019+0.391*pow(b,5.))*peak*sq(accent);
    let tint=mix(AZURE,DAWN,a);
    let upper=pin(p.y-0.017+0.17*(p.x-0.136),0.067);
    let lower=pin(p.y+0.37+0.063*cos(14.*p.x),0.081);
    return tint*dust*(0.14+0.49*ridge+0.94*upper+0.349*lower);
}

fn dreamSkin(p:vec2f,d:f32,gap:f32,t:f32)->vec3f {
    let n=cantusNormal(p,d,gap);
    let light=satur(dot(n,vec3f(0.917,0.014,0.394)));
    let blue=satur(dot(n,vec3f(-0.426,0.867,0.256)));
    let lamp=satur(dot(n,vec3f(0.621,0.621,0.476)));
    let gold=mix(vec3f(0.049,0.299,0.73),SAFRON,0.19+0.091*s.lead.w);
    let shade=smoothstep(-0.318,0.31,p.x);
    let shadow=vec3f(0.019,0.007,0.097);
    let skin=mix(shadow,LAPIS*0.19,0.231+0.79*shade);
    let blush=0.31*pin(p.y+0.076,0.291);
    var col=skin*(0.441+0.514*blue)+AMETHYST*(0.071+0.391*blue);
    col+=gold*(light*light*(0.197+0.48*blush))+0.49*sq(lamp)*mix(AZURE,JADE,0.63*shade);
    col+=0.217*sq(sq(sq(light)))*DAWN+0.31*pow(blue,8.)*JADE;
    let edge=pin(d,0.008);
    col+=edge*mix(AZURE,SAFRON,smoothstep(-0.141,0.247,p.x))*0.51;
    col+=astralInk(p,t)+stardustSkin(p,t);
    col=dreamingLids(col,p,t);
    return songLips(col,p,gap);
}
fn glintStar(p:vec2f,d:f32)->f32 {
    let q=p/d;
    let r2=dot(q,q);
    let star=pin(q.y,0.31)*pin(q.x,2.21)+pin(q.x,0.31)*pin(q.y,2.21);
    return 0.71/(1.+r2)+0.39*star;
}
fn starSapphire(v:vec2f,tint:vec3f)->vec3f {
    let angle=atan2(v.y,v.x);
    let r=length(v);
    if r>2.34 {return vec3f(0.);}
    let cut=0.5+0.5*cos(11.*angle+2.31*r);
    let facet=0.31+0.59*cut+0.39*cos(3.*angle+1.4);
    let edge=0.21+0.76*smoothstep(0.37,0.89,r);
    let fire=tint*(edge*facet+0.062);
    let bezel=SAFRON*(0.612*pin(r-0.941,0.058)+0.29*pin(r-1.19,0.046));
    let flash=vec3f(1.887,1.164,0.821)*glintStar(v-vec2f(0.369,0.384),0.157);
    let reflection=AZURE*pin(r-0.694,0.109)*(1.-smoothstep(-0.67,0.141,v.y));
    return fire*(1.-smoothstep(0.84,0.964,r))+bezel+flash+reflection;
}
// Segmented, lobed corona. Each cup is fed by a different musical band.
fn hymnSun(p:vec2f,t:f32)->vec3f {
    let q=p-vec2f(-0.137,0.059);
    let r=length(q)+0.00001;
    if r>1.576 {return vec3f(0.);}
    let a=atan2(q.y,q.x);
    let n=19.;
    let psi=a+0.084*t+0.09*r;
    let ray=psi*n/TAU;
    let k=floor(ray+0.5);
    let x=fract(ray+0.5)*2.-1.;
    let edge=abs(x);
    let note=0.5+0.49*cos(k*TAU*3./n);
    let band=height(note*127.,0);
    let h=0.906+0.11*band;
    let pillar=0.1*sin(a*3.+0.17*t)*sin(a*3.+0.17*t);
    let y=r-h-0.126*(1.-pow(edge,1.41))+pillar+0.027*cos(PI*x*2.);
    let scallop=pin(y,0.005)+0.36*pin(y+0.028,0.004);
    let flute=r-0.759+0.16*edge+0.073*cos(7.*a-0.167*t);
    let lace=pin(flute,0.009)+0.41*pin(flute+0.033,0.005);
    let leaf=smoothstep(0.487,0.87,r)*(1.-smoothstep(-0.052,0.,y));
    let contour=pin(x,0.051)+0.37*pin(edge-0.748,0.049);
    let wave=0.52+0.43*cos(12.*x+4.71*r);
    let score=leaf*(contour*0.28+0.17*wave+0.479*pin(y+0.11+0.044*edge,0.036));
    let crescent=pin(r-0.756,0.006)+0.69*pin(r-0.721,0.003);
    let jewels=vec2f(x*0.136,r-0.821+pillar*0.413);
    let gems=glintStar(jewels,0.014+0.013*band);
    let backing=0.043+0.073*sq(cos(9.5*psi))+0.019*sin(42.*r-17.*edge);
    let shadow=LAPIS*(0.021+0.381*leaf+0.117*pin(y+0.161,0.219));
    let flame=mix(CARMINE,SAFRON,smoothstep(0.39,0.71,0.5+0.5*sin(3.*a+0.17*t)));
    let finish=mix(AMETHYST,AZURE,satur(note+0.23*band));
    let color=finish*(score+0.53*lace)+flame*(0.53*scallop+0.31*crescent);
    let sun=(color+backing*flame*(1.-smoothstep(-0.107,0.,y)))*0.68+shadow*0.58;
    let halo=sin(0.14*t+7.*psi);
    let chime=pin(sin(17.*psi+2.4*r),0.074)*pin(r-1.131,0.17);
    let beams=0.13*chime+0.139*pin(y,0.164)*(0.38+0.47*sq(halo));
    let mask=smoothstep(0.34,0.69,r)*(1.-smoothstep(1.231,1.549,r));
    let weight=0.97-0.81*smoothstep(0.41,0.934,q.x);
    let pulse=0.463+0.537*pin(cos(a),0.41);
    return (sun+DAWN*0.51*gems+flame*beams)*mask*weight*pulse;
}
fn hymnCrown(input:vec3f,p:vec2f,t:f32)->vec3f {
    let x=p.x;
    let y=p.y;
    let bow=0.559-0.596*sq(x-0.083)-0.031*cos(15.19*x);
    let dy=y-bow;
    let line=pin(dy,0.006)+0.62*pin(dy-0.026,0.009);
    let panel=0.117+0.337*sq(cos(41.*x+14.1*dy));
    let bead=0.5+0.5*sin(82.7*x);
    let trim=panel*(1.-smoothstep(0.01,0.123,abs(dy-0.036)));
    let filigree=0.49*pin(dy+0.076*bead,0.004)+0.31*pin(dy-0.086*bead,0.006);
    let jewel=pow(bead,8.)*pin(dy,0.017);
    let mask=smoothstep(-0.247,0.036,x)*(1.-smoothstep(0.27,0.462,x));
    let gray=vec3f(0.069,0.002,0.119);
    let dark=0.31*pin(dy-0.058,0.071)+0.71*smoothstep(0.046,0.131,dy);
    let ink=mix(input,gray,mask*dark);
    let light=mix(DAWN,SAFRON,0.76*bead);
    let gold=light*(line*0.422+filigree*0.729)+JADE*trim+DAWN*jewel;
    let loc=turn(p-vec2f(0.262,0.51),0.26);
    let gem=starSapphire(loc/vec2f(0.037,0.079),mix(AZURE,JADE,s.lead.z));
    let form=length(loc/vec2f(0.046,0.097));
    return mix(ink+gold*mask,gem,1.-smoothstep(0.961,1.23,form));
}
fn soundLocks(input:vec3f,p:vec2f,t:f32)->vec3f {
    let y=p.y;
    let x=p.x;
    let loops=0.41*sin(t*0.19);
    let tilt=0.18*sin(4.29*y-0.131*t);
    let curl=sin(5.36*y-0.219*t+1.28*sin(4.86*y+0.29*t));
    let wave=0.5+0.5*sin(11.*y+0.381*t);
    let rim=-0.16+0.21*smoothstep(-0.341,0.247,y)+0.121*tilt;
    let boundary=rim+0.081*curl+0.136*smoothstep(0.344,0.601,y);
    let delta=x-boundary;
    if delta>0.081 {return input;}
    let c=vec2f(-0.509+0.041*cos(t*0.31),-0.362+0.13*sin(t*0.391));
    let wind=smoothstep(0.028,0.391,-delta);
    let local=p-c;
    let drift=0.89+0.3*sin(0.28*t+1.31*p.y);
    let eddy=turn(local,6.1*pin(length(local),0.239)*drift)+c;
    let q=mix(p,eddy,wind);
    let d=q.x-boundary+0.089*sin(q.y*7.63+4.37*q.x+0.3*t);
    let locks=6.8*d+0.41*sin(4.12*d-1.39*q.y+t*0.331)+0.248*q.y;
    let pos=locks+0.31*wind*cos(2.39*locks-9.*q.y);
    let id=floor(pos);
    let u=fract(pos);
    let stage=5.73*q.y+0.41*t-id*0.621+1.91*curl;
    let shift=0.5+0.5*cos(stage+3.14*u);
    let strands=0.5+0.5*cos(7.4*u+0.716*sin(6.*y+2.4*d));
    let glints=0.5+0.5*sin(74.*u+1.74*sin(13.*y+1.42*u));
    let hair=mix(LAPIS,AMETHYST,0.5+0.5*sin(id*3.13+0.32*t));
    let silk=mix(hair,AZURE,0.184+0.713*shift);
    let crest=0.041+0.536*sq(shift)+0.15*strands;
    let base=0.15+0.47*pin(u-0.59,0.233)+0.31*pin(u-0.171,0.083);
    let sheen=0.14*glints+0.52*pin(u-0.483,0.043)+0.82*pin(u-0.924,0.016);
    let ink=silk*crest*(base+sheen);
    let foil=mix(AZURE,SAFRON,smoothstep(-4.37,-0.631,id))*(0.139+0.346*wave)*pin(u-0.078,0.033);
    let beads=DAWN*sq(pin(sin(24.*q.y+id+loops),0.23))*pin(u-0.081,0.089);
    let depth=pin(x+0.153,0.286);
    let fade=1.-smoothstep(0.61,0.801,y);
    let flowing=(ink+foil+0.71*beads)*(0.36+0.69*depth);
    let edge=pin(delta,0.005)*mix(AZURE,DAWN,wave);
    let cover=(1.-smoothstep(-0.013,0.044,delta))*fade;
    return mix(input,flowing,cover)+0.37*edge*fade;
}
fn earrings(input:vec3f,p:vec2f,t:f32)->vec3f {
    let q=p-vec2f(-0.137,-0.041);
    let size=0.132+0.017*s.lead.z;
    let r=length(q);
    let a=atan2(q.y,q.x);
    let needle=0.5+0.5*cos(12.*a-0.34*t);
    let ring=pin(r-size,0.005)+0.383*pin(r-size+0.033,0.004);
    let petals=pin(r-size*(0.799+0.577*needle),0.006)*needle;
    let beads=pin(r-size*0.89,0.009)*pow(needle,6.);
    let drop=turn(q,-0.23*sin(0.84*t));
    let stem=pin(drop.x,0.004)*smoothstep(0.1,0.189,-drop.y)*(1.-smoothstep(0.281,0.387,-drop.y));
    let pendant=starSapphire((drop+vec2f(0.,0.321))/vec2f(0.029,0.05),CARMINE);
    let metal=SAFRON*(0.391*ring+0.471*petals+0.661*stem)+DAWN*beads;
    let lapis=starSapphire(q/vec2f(0.08,0.089),mix(LAPIS,JADE,0.31+0.47*s.lead.w));
    let occlusion=1.-smoothstep(0.083,size,r);
    return mix(input,vec3f(0.04,0.001,0.079),occlusion)+0.671*metal+0.755*pendant+0.71*lapis;
}

// In the center of the spiral, steady tones build a tiny glass planet.
// The shell is projected from a rotating sphere with its own horizon.
fn chimeGlass(p:vec2f,t:f32)->vec3f {
    let radius=0.097+0.032*s.gesture.z+0.057*s.melody.z+0.016*s.diction.y;
    let q=p/radius;
    let r=length(q);
    let a=atan2(q.y,q.x);
    let flare=SAFRON*(0.152+0.109*s.lead.z)*pin(r,1.46);
    if r>2.36 {return flare;}
    let rim=pin(r-1.,0.036)+0.331*pin(r-1.129,0.031);
    let z=sqrt(max(0.,1.-dot(q,q)));
    let n=pose(vec3f(q,z),0.37*sin(0.23*t),-0.53*t-0.71*s.lead.w,0.19*t);
    let lattice=sin(5.9*n.xy+3.7*n.yz+0.33*t)+cos(4.7*n.yz-1.1*n.zx-0.173*t);
    let liquid=sin(4.1*n.z+2.41*lattice.x+1.31*lattice.y);
    let shield=pin(liquid,0.186)+0.37*pin(abs(liquid)-0.31,0.123);
    let veil=0.5+0.5*sin(0.76*lattice.x+3.9*liquid);
    let liquidGlow=mix(AMETHYST,CARMINE,0.47+0.51*sin(1.91*n.z+3.1*liquid+0.43*t));
    let fire=mix(liquidGlow,SAFRON,sq(veil));
    let depth=0.041+0.64*sq(satur(0.29+0.54*n.x+0.51*n.y))+0.32*s.lead.z;
    let pearl=fire*(0.087+0.39*veil)*depth+0.273*shield*DAWN;
    let flash=vec3f(1.2)*glintStar(q-vec2f(-0.37,0.347),0.123);
    let surface=pearl+flash+AZURE*(0.129+0.33*sq(1.-z));
    let lens=pow(0.5+0.5*cos(8.*a+0.057*t),7.);
    let wave=0.124*cos(8.*a-0.78*t)+0.036*cos(17.*a+0.471*t);
    let petal=pin(r-1.51-0.261*lens,0.055)+0.67*pin(r-1.23-wave,0.043);
    let bloom=0.31*mix(AZURE,SAFRON,lens)*petal;
    let sun=mix(DAWN,CARMINE,0.361*veil)*rim;
    let glow=(surface*(1.-smoothstep(0.937,1.023,r))+sun*0.571+bloom);
    return flare+glow*(1.-smoothstep(1.76,2.27,r));
}
fn cantusSky(p:vec2f,t:f32)->vec3f {
    let q=p-chimePosition(t);
    let r=length(q);
    let a=atan2(q.y,q.x);
    let theta=2.16*log(r+0.231)-0.123*t;
    let plume=0.5+0.5*cos(3.*a+theta+0.87*sin(2.*theta+3.*a));
    let blue=vec3f(0.012,0.017,0.123);
    let cloud=pin(r-0.43,0.49)*(0.036+0.13*plume);
    let light=mix(AZURE,AMETHYST,0.52+0.46*sin(a+theta));
    let ray=0.31+0.69*pin(sin(9.*a+0.4*theta+0.31*t),0.131);
    let flare=0.297+0.29*s.melody.w;
    let fan=(0.31+0.53*s.melody.w)*mix(AMETHYST,CARMINE,plume)*pin(r-flare,0.173)*ray;
    let seed=chimeGlass(q,t);
    let background=(cloud*light+blue*pin(r-0.76,0.643)+fan)*smoothstep(0.106,0.209,r);
    return background+seed;
}
@fragment fn canticle(pixel:Pixel)->@location(0) vec4f {
    let q=domain(pixel,9u);
    if q.gain<=0. {return vec4f(0.);}
    let pose=cantusPose();
    let p=turn(q.p-pose.xy,-pose.z);
    let t=s.orbit.x;
    let gap=jawSong();
    let border=profile(p.y,gap);
    let d=p.x-border;
    var col=cantusSky(q.p,t)+hymnSun(p,t);
    if d<0.009 && p.y<0.745 && p.x> -0.581 {
        let mask=smoothstep(-0.574,-0.367,p.x)*(1.-smoothstep(0.479,0.687,p.y));
        let front=1.-smoothstep(-0.003,0.002,d);
        col=mix(col,dreamSkin(p,d,gap,t),mask*front);
    }
    if p.x<0.567 {
        col=soundLocks(col,p,t);
        col=hymnCrown(col,p,t);
        col=earrings(col,p,t);
    }
    return expose(q,col);
}
